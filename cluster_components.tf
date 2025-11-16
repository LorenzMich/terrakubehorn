resource "helm_release" "cilium" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [null_resource.verify_cluster]

  name       = "cilium"
  repository = "https://helm.cilium.io/"
  chart      = "cilium"
  version    = "1.18.3"
  namespace  = "kube-system"

  timeout = 300
  wait    = true

  set {
    name  = "ipam.mode"
    value = "kubernetes"
  }

  set {
    name  = "kubeProxyReplacement"
    value = "true"
  }

  set {
    name  = "k8sServiceHost"
    value = local.master_primary_ip
  }

  set {
    name  = "k8sServicePort"
    value = "6443"
  }

  set {
    name  = "hubble.relay.enabled"
    value = "true"
  }

  set {
    name  = "hubble.ui.enabled"
    value = "true"
  }

  set {
    name  = "l2announcements.enabled"
    value = "true"
  }

  set {
    name  = "externalIPs.enabled"
    value = "true"
  }
}

resource "null_resource" "wait_for_cilium" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [helm_release.cilium]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "kubectl wait --for=condition=ready pod -l k8s-app=cilium -n kube-system --timeout=300s"
    ]
  }
}

resource "kubectl_manifest" "cilium_l2_announcement_policy" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [null_resource.wait_for_cilium]

  yaml_body = <<-YAML
    apiVersion: cilium.io/v2alpha1
    kind: CiliumL2AnnouncementPolicy
    metadata:
      name: default-l2-policy
      namespace: kube-system
    spec:
      loadBalancerIPs: true
      interfaces:
      - ^eth[0-9]+
      nodeSelector:
        matchLabels: {}
  YAML
}

resource "kubectl_manifest" "cilium_loadbalancer_pool" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [kubectl_manifest.cilium_l2_announcement_policy]

  yaml_body = <<-YAML
    apiVersion: cilium.io/v2alpha1
    kind: CiliumLoadBalancerIPPool
    metadata:
      name: default-pool
      namespace: kube-system
    spec:
      blocks:
      - cidr: "${var.loadbalancer_ip_range}"
  YAML
}

resource "helm_release" "metrics_server" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [null_resource.wait_for_longhorn]

  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = "3.13.0"
  namespace  = "kube-system"

  timeout = 300
  wait    = true

  set {
    name  = "args[0]"
    value = "--kubelet-insecure-tls"
  }
}

resource "null_resource" "wait_for_metrics_server" {
  count      = var.install_cilium ? 1 : 0
  depends_on = [helm_release.metrics_server]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=metrics-server -n kube-system --timeout=300s || true"
    ]
  }
}

resource "helm_release" "longhorn" {
  count      = var.install_longhorn ? 1 : 0
  depends_on = [null_resource.wait_for_cilium]

  name       = "longhorn"
  repository = "https://charts.longhorn.io"
  chart      = "longhorn"
  version    = "1.10.0"
  namespace  = "longhorn-system"

  create_namespace = true
  timeout          = 300
  wait             = true

  set {
    name  = "defaultSettings.defaultReplicaCount"
    value = "2"
    type  = "string"
  }

  set {
    name  = "defaultSettings.defaultDataPath"
    value = "/mnt/longhorn"
  }

  set {
    name  = "persistence.defaultClass"
    value = "true"
  }

  set {
    name  = "persistence.defaultClassReplicaCount"
    value = "2"
    type  = "string"
  }

  set {
    name  = "defaultSettings.replicaSoftAntiAffinity"
    value = "false"
  }

  set {
    name  = "defaultSettings.replicaZoneSoftAntiAffinity"
    value = "false"
  }

  set {
    name  = "defaultSettings.replicaAutoBalance"
    value = "best-effort"
  }

  set {
    name  = "ingress.enabled"
    value = "false"
  }
}

resource "null_resource" "wait_for_longhorn" {
  count      = var.install_longhorn ? 1 : 0
  depends_on = [helm_release.longhorn]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "kubectl wait --for=condition=ready pod -l app=longhorn-manager -n longhorn-system --timeout=300s"
    ]
  }
}

resource "kubectl_manifest" "longhorn_storageclass_zone" {
  count      = var.install_longhorn ? 1 : 0
  depends_on = [null_resource.wait_for_longhorn]

  yaml_body = <<-YAML
    apiVersion: storage.k8s.io/v1
    kind: StorageClass
    metadata:
      name: longhorn-zone-aware
      annotations:
        storageclass.kubernetes.io/is-default-class: "false"
    provisioner: driver.longhorn.io
    allowVolumeExpansion: true
    reclaimPolicy: Delete
    volumeBindingMode: Immediate
    parameters:
      numberOfReplicas: "${var.longhorn_replica_count}"
      staleReplicaTimeout: "30"
      fromBackup: ""
      fsType: "ext4"
      dataLocality: "disabled"
      replicaAutoBalance: "best-effort"
  YAML
}

resource "helm_release" "flux" {
  count      = var.install_flux ? 1 : 0
  depends_on = [null_resource.wait_for_metrics_server]

  name       = "flux"
  repository = "https://fluxcd-community.github.io/helm-charts"
  chart      = "flux2"
  version    = "2.17.1"
  namespace  = "flux-system"

  create_namespace = true
  timeout          = 600
  wait             = true
  disable_webhooks = true
}

resource "kubernetes_secret" "flux_git_ssh" {
  count      = var.install_flux && var.flux_git_repository != "" ? 1 : 0
  depends_on = [helm_release.flux]

  metadata {
    name      = "flux-system"
    namespace = "flux-system"
  }

  data = {
    identity       = file(var.flux_ssh_private_key_path)
    "identity.pub" = file("${var.flux_ssh_private_key_path}.pub")
    known_hosts    = "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"
  }

  type = "Opaque"
}

resource "kubectl_manifest" "flux_git_repository" {
  count      = var.install_flux && var.flux_git_repository != "" ? 1 : 0
  depends_on = [kubernetes_secret.flux_git_ssh]

  yaml_body = <<-YAML
    apiVersion: source.toolkit.fluxcd.io/v1
    kind: GitRepository
    metadata:
      name: flux-system
      namespace: flux-system
    spec:
      interval: 1m0s
      ref:
        branch: ${var.flux_git_branch}
      url: ${var.flux_git_repository}
      secretRef:
        name: flux-system
  YAML
}

resource "kubectl_manifest" "flux_kustomization" {
  count      = var.install_flux && var.flux_git_repository != "" ? 1 : 0
  depends_on = [kubectl_manifest.flux_git_repository]

  yaml_body = <<-YAML
    apiVersion: kustomize.toolkit.fluxcd.io/v1
    kind: Kustomization
    metadata:
      name: flux-system
      namespace: flux-system
    spec:
      interval: 10m0s
      path: ${var.flux_git_path}
      prune: true
      sourceRef:
        kind: GitRepository
        name: flux-system
  YAML
}

resource "null_resource" "cluster_info" {
  depends_on = [
    helm_release.cilium,
    helm_release.metrics_server,
    helm_release.longhorn,
    helm_release.flux
  ]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = local.master_primary_ip
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "kubectl get nodes -o wide",
      "kubectl get pods -A"
    ]
  }
}
