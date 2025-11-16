variable "proxmox_api_endpoint" {
  type        = string
  description = "Proxmox API endpoint (https://host:8006)"
}

variable "proxmox_api_token" {
  type        = string
  description = "Proxmox API token"
  sensitive   = true
}

variable "proxmox_node_master" {
  type    = string
  default = "citadel"
}

variable "snippets_datastore" {
  type        = string
  default     = "local"
  description = "Storage Proxmox per snippet e ISO (deve supportare content type 'snippets' e 'iso')"
}

variable "proxmox_nodes" {
  type = list(object({
    name             = string
    worker_count     = number
    os_storage       = string
    longhorn_storage = string
  }))
  default = [
    {
      name             = "citadel"
      worker_count     = 2
      os_storage       = "local-nvme"
      longhorn_storage = "local-hdd"
    },
    {
      name             = "portalforge"
      worker_count     = 2
      os_storage       = "local"
      longhorn_storage = "dell_ssd"
    }
  ]
  description = "Configurazione nodi Proxmox con storage dedicati"
}

variable "master_count" {
  type    = number
  default = 1
}

variable "worker_count" {
  type    = number
  default = 4
}

variable "cluster_name" {
  type    = string
  default = "homelab-k8s"
}

variable "kubernetes_version" {
  type    = string
  default = "1.31"
}

variable "network_subnet" {
  type    = string
  default = "192.168.178"
}

variable "network_gateway" {
  type    = string
  default = "192.168.178.1"
}

variable "master_ip_start" {
  type    = number
  default = 81
}

variable "worker_ip_start" {
  type    = number
  default = 91
}

variable "pod_network_cidr" {
  type    = string
  default = "10.244.0.0/16"
}

variable "service_cidr" {
  type    = string
  default = "10.96.0.0/12"
}

variable "loadbalancer_ip_range" {
  type        = string
  default     = "192.168.178.120/29"
  description = "IP range for Cilium LoadBalancer"
}

variable "master_cpu_cores" {
  type    = number
  default = 2
}

variable "master_memory_mb" {
  type    = number
  default = 4096
}

variable "master_disk_size_gb" {
  type    = number
  default = 20
}

variable "worker_cpu_cores" {
  type    = number
  default = 2
}

variable "worker_memory_mb" {
  type    = number
  default = 4096
}

variable "worker_disk_size_gb" {
  type    = number
  default = 25
}

variable "worker_longhorn_disk_size_gb" {
  type    = number
  default = 150
  description = "Dimensione disco Longhorn per ogni worker (GB)"
}

variable "ssh_user" {
  type    = string
  default = "k8s-admin"
}

variable "ssh_public_key" {
  type = string
}

variable "ssh_private_key_path" {
  type    = string
  default = "~/.ssh/id_rsa"
}

variable "install_cilium" {
  type    = bool
  default = true
}

variable "install_longhorn" {
  type    = bool
  default = true
}

variable "longhorn_replica_count" {
  type    = number
  default = 2
}

variable "install_flux" {
  type    = bool
  default = true
}

variable "flux_git_repository" {
  type        = string
  description = "Git repository URL for FluxCD (es: https://github.com/user/repo)"
  default     = ""
}

variable "flux_git_branch" {
  type    = string
  default = "main"
}

variable "flux_git_path" {
  type    = string
  default = "deployfile/homelab"
}

variable "flux_ssh_private_key_path" {
  type        = string
  description = "Path to SSH private key for FluxCD Git access"
  default     = "~/.ssh/flux-kube-deploy"
}
