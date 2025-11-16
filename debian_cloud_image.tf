locals {
  unique_node_names = distinct([for node in var.proxmox_nodes : node.name])
}

resource "proxmox_virtual_environment_file" "debian_cloud_image" {
  for_each = toset(concat([var.proxmox_node_master], local.unique_node_names))
  
  content_type = "iso"
  datastore_id = var.snippets_datastore
  node_name    = each.value

  source_file {
    path      = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2"
    file_name = "debian-13-genericcloud-amd64.img"
  }
}
