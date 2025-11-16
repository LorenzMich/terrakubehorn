terraform {
  required_version = ">= 1.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.85.1"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35.1"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17.0"
    }
    kubectl = {
      source  = "gavinbunney/kubectl"
      version = "~> 1.19.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2.4"
    }
  }
}

provider "proxmox" {
  endpoint  = var.proxmox_api_endpoint
  api_token = var.proxmox_api_token
  insecure  = true

  ssh {
    agent    = true
    username = "root"
  }
}

data "local_file" "kubeconfig" {
  depends_on = [null_resource.k8s_init_master]
  filename   = "${path.cwd}/kubeconfig"
}

locals {
  kubeconfig_content = try(yamldecode(data.local_file.kubeconfig.content), null)
  
  kube_host     = try(local.kubeconfig_content.clusters[0].cluster.server, null)
  kube_ca_cert  = try(base64decode(local.kubeconfig_content.clusters[0].cluster["certificate-authority-data"]), null)
  kube_client_cert = try(base64decode(local.kubeconfig_content.users[0].user["client-certificate-data"]), null)
  kube_client_key  = try(base64decode(local.kubeconfig_content.users[0].user["client-key-data"]), null)
}

provider "kubernetes" {
  host                   = local.kube_host
  cluster_ca_certificate = local.kube_ca_cert
  client_certificate     = local.kube_client_cert
  client_key             = local.kube_client_key
}

provider "helm" {
  kubernetes {
    host                   = local.kube_host
    cluster_ca_certificate = local.kube_ca_cert
    client_certificate     = local.kube_client_cert
    client_key             = local.kube_client_key
  }
}

provider "kubectl" {
  host                   = local.kube_host
  cluster_ca_certificate = local.kube_ca_cert
  client_certificate     = local.kube_client_cert
  client_key             = local.kube_client_key
  load_config_file       = false
  apply_retry_count      = 15
}
