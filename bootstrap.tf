resource "null_resource" "wait_for_vms" {
  depends_on = [
    proxmox_virtual_environment_vm.k8s_master,
    proxmox_virtual_environment_vm.k8s_worker
  ]

  provisioner "local-exec" {
    command = <<-EOT
      timeout=300
      start_time=$(date +%s)
      
      for ip in ${join(" ", concat(local.master_ips, local.worker_ips))}; do
        while ! ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 ${var.ssh_user}@$ip "true" 2>/dev/null; do
          current_time=$(date +%s)
          elapsed=$((current_time - start_time))
          
          if [ $elapsed -ge $timeout ]; then
            exit 1
          fi
          
          sleep 5
        done
      done
    EOT
  }
}

resource "null_resource" "prepare_longhorn_disks" {
  count      = var.install_longhorn ? var.worker_count : 0
  depends_on = [null_resource.wait_for_vms]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.worker_ips[count.index]
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "DISK=/dev/sdb",
      "MOUNT=/mnt/longhorn",
      "if mountpoint -q $MOUNT; then",
      "  exit 0",
      "fi",
      "if ! sudo blkid $DISK | grep -q ext4; then",
      "  sudo mkfs.ext4 -F $DISK",
      "fi",
      "sudo mkdir -p $MOUNT",
      "DISK_UUID=$(sudo blkid -s UUID -o value $DISK)",
      "if ! grep -q \"$MOUNT\" /etc/fstab; then",
      "  echo \"UUID=$DISK_UUID $MOUNT ext4 defaults,nofail 0 2\" | sudo tee -a /etc/fstab",
      "fi",
      "sudo systemctl daemon-reload",
      "sudo mount -a",
      "sudo chmod 755 $MOUNT"
    ]
  }
}

resource "null_resource" "k8s_init_master" {
  depends_on = [null_resource.prepare_longhorn_disks]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "set -e",
      "sudo kubeadm init --pod-network-cidr=${var.pod_network_cidr} --service-cidr=${var.service_cidr} --apiserver-advertise-address=${local.master_primary_ip} --node-name=k8s-cp-1 --skip-phases=addon/kube-proxy",
      "mkdir -p $HOME/.kube",
      "sudo cp -f /etc/kubernetes/admin.conf $HOME/.kube/config",
      "sudo chown $(id -u):$(id -g) $HOME/.kube/config",
      "sudo kubeadm token create --print-join-command > /tmp/join-command.sh",
      "chmod +x /tmp/join-command.sh"
    ]
  }

  provisioner "local-exec" {
    command = "scp -o StrictHostKeyChecking=no ${var.ssh_user}@${local.master_primary_ip}:~/.kube/config ./kubeconfig"
  }

  provisioner "local-exec" {
    command = "scp -o StrictHostKeyChecking=no ${var.ssh_user}@${local.master_primary_ip}:/tmp/join-command.sh ./join-command.sh"
  }
}

resource "null_resource" "k8s_join_workers" {
  count      = var.worker_count
  depends_on = [null_resource.k8s_init_master]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.worker_ips[count.index]
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "file" {
    source      = "./join-command.sh"
    destination = "/tmp/join-command.sh"
  }

  provisioner "remote-exec" {
    inline = [
      "set -e",
      "sudo bash /tmp/join-command.sh"
    ]
  }
}

resource "null_resource" "label_workers_zone" {
  count      = var.worker_count
  depends_on = [null_resource.k8s_join_workers]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "NODE_NAME=k8s-worker-${count.index + 1}",
      "PROXMOX_NODE=${local.proxmox_node_workers[count.index]}",
      "kubectl wait --for=condition=ready node $NODE_NAME --timeout=300s",
      "kubectl label node $NODE_NAME topology.kubernetes.io/zone=$PROXMOX_NODE --overwrite",
      "kubectl label node $NODE_NAME node.longhorn.io/create-default-disk=config --overwrite"
    ]
  }
}

resource "null_resource" "verify_cluster" {
  depends_on = [null_resource.label_workers_zone]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "kubectl wait --for=condition=ready node --all --timeout=300s",
      "kubectl get nodes -o wide",
      "kubectl get nodes --show-labels | grep topology.kubernetes.io/zone"
    ]
  }
}
