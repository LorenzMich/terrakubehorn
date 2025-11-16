output "master_ips" {
  value       = local.master_ips
  description = "IP addresses of master nodes"
}

output "worker_ips" {
  value       = local.worker_ips
  description = "IP addresses of worker nodes"
}

output "k8s_api_endpoint" {
  value       = local.k8s_api_endpoint
  description = "Kubernetes API endpoint"
}

output "kubeconfig_path" {
  value       = "${path.cwd}/kubeconfig"
  description = "Path to kubeconfig file"
}

output "kubectl_command" {
  value       = "export KUBECONFIG=${path.cwd}/kubeconfig && kubectl get nodes"
  description = "Command to access the cluster"
}
