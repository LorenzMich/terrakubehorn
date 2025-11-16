resource "proxmox_virtual_environment_vm" "k8s_master" {
  count       = var.master_count
  name        = "k8s-cp-${count.index + 1}"
  description = "Kubernetes Control Plane ${count.index + 1}"
  tags        = concat(local.common_tags, ["k8s-cp"])
  node_name   = var.proxmox_node_master
  vm_id       = 6001 + count.index

  cpu {
    cores = var.master_cpu_cores
    type  = "host"
  }

  memory {
    dedicated = var.master_memory_mb
    floating  = var.master_memory_mb / 2
  }

  agent {
    enabled = true
  }

  startup {
    order      = "3"
    up_delay   = "60"
    down_delay = "60"
  }

  network_device {
    bridge = "vmbr0"
  }

  disk {
    datastore_id = var.proxmox_nodes[0].os_storage
    file_id      = proxmox_virtual_environment_file.debian_cloud_image[var.proxmox_node_master].id
    interface    = "scsi0"
    size         = var.master_disk_size_gb
  }

  serial_device {}

  operating_system {
    type = "l26"
  }

  lifecycle {
    ignore_changes = [network_device]
  }

  initialization {
    datastore_id      = var.proxmox_nodes[0].os_storage
    user_data_file_id = proxmox_virtual_environment_file.cloud_config_master[count.index].id

    ip_config {
      ipv4 {
        address = "${local.master_ips[count.index]}/24"
        gateway = var.network_gateway
      }
    }
  }
}

resource "proxmox_virtual_environment_vm" "k8s_worker" {
  count       = var.worker_count
  name        = "k8s-worker-${count.index + 1}"
  description = "Kubernetes Worker ${count.index + 1}"
  tags        = concat(local.common_tags, ["k8s-worker"])
  node_name   = local.proxmox_node_workers[count.index]
  vm_id       = 6011 + count.index

  cpu {
    cores = var.worker_cpu_cores
    type  = "host"
  }

  memory {
    dedicated = var.worker_memory_mb
    floating  = var.worker_memory_mb / 2
  }

  agent {
    enabled = true
  }

  startup {
    order      = "3"
    up_delay   = "60"
    down_delay = "60"
  }

  network_device {
    bridge = "vmbr0"
  }

  disk {
    datastore_id = local.worker_os_storage_map[count.index]
    file_id      = proxmox_virtual_environment_file.debian_cloud_image[local.proxmox_node_workers[count.index]].id
    interface    = "scsi0"
    size         = var.worker_disk_size_gb
  }

  disk {
    datastore_id = local.worker_longhorn_storage_map[count.index]
    interface    = "scsi1"
    size         = var.worker_longhorn_disk_size_gb
    file_format  = "raw"
  }

  serial_device {}

  operating_system {
    type = "l26"
  }

  lifecycle {
    ignore_changes = [network_device]
  }

  initialization {
    datastore_id      = local.worker_os_storage_map[count.index]
    user_data_file_id = proxmox_virtual_environment_file.cloud_config_worker[count.index].id

    ip_config {
      ipv4 {
        address = "${local.worker_ips[count.index]}/24"
        gateway = var.network_gateway
      }
    }
  }
}
