# Registers this cluster with Argo CD on the hub. addons = "true" brings in the
# shared add-ons. Argo signs its own short-lived EKS tokens, so there are no
# credentials in here.
resource "kubernetes_secret_v1" "argocd_cluster" {
  count    = var.enabled ? 1 : 0
  provider = kubernetes.hub

  metadata {
    name      = "cluster-${local.cluster_name}"
    namespace = local.hub.argocd_namespace
    labels = merge(
      { "argocd.argoproj.io/secret-type" = "cluster" },
      var.argo_managed ? { addons = "true" } : {},
    )
  }

  data = {
    name   = local.cluster_name
    server = module.eks.cluster_endpoint
    config = jsonencode({
      awsAuthConfig   = { clusterName = local.cluster_name }
      tlsClientConfig = { insecure = false, caData = module.eks.cluster_certificate_authority_data }
    })
  }

  # Wait for the nodes, the access entries and the Pod Identity associations:
  # pods get credentials only if the association exists when they start.
  depends_on = [module.eks, aws_eks_pod_identity_association.this]
}
