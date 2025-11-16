# Kubernetes Homelab - Terraform Automation

## Italiano

Progetto Terraform per deployment automatizzato di cluster Kubernetes su infrastruttura Proxmox. Crea e configura un cluster HA con CNI Cilium, storage distribuito Longhorn e GitOps tramite FluxCD.

### File

- `provider.tf` - Configurazione provider Terraform (Proxmox, Kubernetes, Helm, Kubectl)
- `variables.tf` - Definizione variabili di configurazione
- `locals.tf` - Valori locali calcolati (IP, nodi, tag)
- `debian_cloud_image.tf` - Download e gestione immagine cloud Debian
- `cloud_config.tf` - Configurazione cloud-init per VM
- `k8s-cluster.tf` - Risorse VM per master e worker nodes
- `bootstrap.tf` - Inizializzazione cluster Kubernetes e join dei nodi
- `cluster_components.tf` - Deploy componenti (Cilium, Longhorn, Metrics Server, FluxCD)
- `outputs.tf` - Output valori utili (IP, kubeconfig, comandi)

---

## English

Terraform project for automated Kubernetes cluster deployment on Proxmox infrastructure. Creates and configures an HA cluster with Cilium CNI, Longhorn distributed storage, and GitOps via FluxCD.

### Files

- `provider.tf` - Terraform providers configuration (Proxmox, Kubernetes, Helm, Kubectl)
- `variables.tf` - Configuration variables definition
- `locals.tf` - Computed local values (IPs, nodes, tags)
- `debian_cloud_image.tf` - Debian cloud image download and management
- `cloud_config.tf` - Cloud-init configuration for VMs
- `k8s-cluster.tf` - VM resources for master and worker nodes
- `bootstrap.tf` - Kubernetes cluster initialization and node joining
- `cluster_components.tf` - Components deployment (Cilium, Longhorn, Metrics Server, FluxCD)
- `outputs.tf` - Useful output values (IPs, kubeconfig, commands)
