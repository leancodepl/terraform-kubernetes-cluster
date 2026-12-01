# Kubernetes Gateway API CRDs (standard channel). Required for Istio waypoint proxies (L7).
# See charts/gateway-api-crds/Chart.yaml for version info and update instructions.
#
# Version selection:
# - var.gateway_api_crds_version = null: vendored charts/gateway-api-crds/files/standard-install.yaml.
# - var.gateway_api_crds_version set: upstream standard-install.yaml for that release, passed to the
#   same chart as a value, so the Helm release (and CRD ownership) stays the same.
#
# The Standard channel is backwards-compatible -- upgrading CRDs is additive and safe for existing resources.
#
# AKS note: AKS offers managed Gateway API CRDs (preview), currently v1.2.1/v1.3.0,
# but those can lag behind the versions required by newer Istio releases.
# https://learn.microsoft.com/en-us/azure/aks/managed-gateway-api
locals {
  gateway_api_crds_version_override = var.gateway_api_crds_version == null ? null : trimprefix(trimspace(var.gateway_api_crds_version), "v")
  gateway_api_crds_download_enabled = var.install_gateway_api_crds != "none" && local.gateway_api_crds_version_override != null
  gateway_api_crds_url = local.gateway_api_crds_version_override == null ? null : format(
    "https://github.com/kubernetes-sigs/gateway-api/releases/download/v%s/standard-install.yaml",
    local.gateway_api_crds_version_override,
  )
}

data "http" "gateway_api_crds" {
  count = local.gateway_api_crds_download_enabled ? 1 : 0
  url   = local.gateway_api_crds_url

  lifecycle {
    postcondition {
      condition     = self.status_code == 200
      error_message = format("Failed to download Gateway API CRDs v%s from %s (HTTP status: %d).", local.gateway_api_crds_version_override, local.gateway_api_crds_url, self.status_code)
    }
  }
}

resource "helm_release" "gateway_api_crds" {
  count = var.install_gateway_api_crds == "none" ? 0 : 1

  name           = "gateway-api-crds"
  namespace      = kubernetes_namespace_v1.istio_system.metadata[0].name
  chart          = "${path.module}/charts/gateway-api-crds"
  take_ownership = var.install_gateway_api_crds == "install_and_take_ownership"

  # The manifest is ~700 KB; marked sensitive to keep it out of plan output.
  values = local.gateway_api_crds_download_enabled ? [
    sensitive(yamlencode({ manifest = data.http.gateway_api_crds[0].response_body })),
  ] : []

  depends_on = [
    terraform_data.kubernetes_compatibility_guard,
    terraform_data.gateway_api_compatibility_guard,
  ]
}
