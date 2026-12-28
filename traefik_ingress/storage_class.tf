resource "kubernetes_storage_class_v1" "traefik_acme_csi" {
  metadata {
    name   = "traefik-acme-csi"
    labels = local.ns_labels
  }
  storage_provisioner    = "file.csi.azure.com"
  reclaim_policy         = "Retain" # The volume holds all the certificates, don't lose them along with the PVC.
  volume_binding_mode    = "Immediate"
  mount_options          = ["dir_mode=0777", "file_mode=0600", "uid=65532", "gid=65532", "mfsymlinks", "nosharesock", "actimeo=30"]
  allow_volume_expansion = false
  parameters = {
    skuName = "Standard_LRS"
  }
}
