locals {
  proxmox_node_workers = flatten([
    for node in var.proxmox_nodes : [
      for i in range(node.worker_count) : node.name
    ]
  ])

  worker_os_storage_map = flatten([
    for node in var.proxmox_nodes : [
      for i in range(node.worker_count) : node.os_storage
    ]
  ])

  worker_longhorn_storage_map = flatten([
    for node in var.proxmox_nodes : [
      for i in range(node.worker_count) : node.longhorn_storage
    ]
  ])

  master_ips = [
    for i in range(var.master_count) :
    "${var.network_subnet}.${var.master_ip_start + i}"
  ]

  worker_ips = [
    for i in range(var.worker_count) :
    "${var.network_subnet}.${var.worker_ip_start + i}"
  ]

  master_primary_ip = local.master_ips[0]
  k8s_api_endpoint  = "${local.master_primary_ip}:6443"
  common_tags       = ["terraform", "kubernetes", var.cluster_name]
  timezone          = "Europe/Rome"
}
