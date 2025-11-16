locals {
  cloud_config_base = <<-EOF
    packages:
      - qemu-guest-agent
      - apt-transport-https
      - ca-certificates
      - curl
      - gnupg
      - containerd
      - open-iscsi
      - nfs-common
      - conntrack
      - socat
      - ebtables
    
    timezone: ${local.timezone}
    
    users:
      - name: ${var.ssh_user}
        groups: sudo
        shell: /bin/bash
        ssh-authorized-keys:
          - ${var.ssh_public_key}
        sudo: ALL=(ALL) NOPASSWD:ALL
    
    write_files:
      - path: /etc/modules-load.d/k8s.conf
        content: |
          overlay
          br_netfilter
        permissions: '0644'
      
      - path: /etc/sysctl.d/k8s.conf
        content: |
          net.bridge.bridge-nf-call-iptables  = 1
          net.bridge.bridge-nf-call-ip6tables = 1
          net.ipv4.ip_forward                 = 1
        permissions: '0644'
    
    runcmd:
      - swapoff -a
      - sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab
      - modprobe overlay
      - modprobe br_netfilter
      - sysctl --system
      - mkdir -p /etc/containerd
      - containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/' | sed 's|bin_dir = "/usr/lib/cni"|bin_dir = "/opt/cni/bin"|' > /etc/containerd/config.toml
      - systemctl restart containerd
      - systemctl enable containerd
      - mkdir -p /etc/apt/keyrings
      - curl -fsSL https://pkgs.k8s.io/core:/stable:/v${var.kubernetes_version}/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
      - echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v${var.kubernetes_version}/deb/ /' > /etc/apt/sources.list.d/kubernetes.list
      - apt-get update
      - apt-get install -y kubelet kubeadm kubectl
      - apt-mark hold kubelet kubeadm kubectl
      - systemctl enable kubelet
    
    power_state:
      delay: now
      mode: reboot
      message: Rebooting after cloud-init
      condition: true
  EOF
}

resource "proxmox_virtual_environment_file" "cloud_config_master" {
  count        = var.master_count
  content_type = "snippets"
  datastore_id = var.snippets_datastore
  node_name    = var.proxmox_node_master

  source_raw {
    data = <<-EOF
    #cloud-config
    hostname: k8s-cp-${count.index + 1}
    fqdn: k8s-cp-${count.index + 1}.local
    ${local.cloud_config_base}
    EOF

    file_name = "k8s-cp-${count.index + 1}.cloud-config.yaml"
  }
}

resource "proxmox_virtual_environment_file" "cloud_config_worker" {
  for_each = {
    for idx in range(var.worker_count) : idx => {
      node_name = local.proxmox_node_workers[idx]
      worker_id = idx + 1
    }
  }

  content_type = "snippets"
  datastore_id = var.snippets_datastore
  node_name    = each.value.node_name

  source_raw {
    data = <<-EOF
    #cloud-config
    hostname: k8s-worker-${each.value.worker_id}
    fqdn: k8s-worker-${each.value.worker_id}.local
    ${local.cloud_config_base}
    EOF

    file_name = "k8s-worker-${each.value.worker_id}.cloud-config.yaml"
  }
}
