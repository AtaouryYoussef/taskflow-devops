# Ce que K3s installe tout seul au premier démarrage :
# il applique chaque fichier déposé dans son dossier "manifests".

resource "random_password" "db" {
  for_each = toset(["dev", "recette", "production"])
  length   = 24
  special  = false
}

resource "random_password" "grafana" {
  length  = 20
  special = false
}

locals {
  monitoring_values = templatefile("${path.module}/platform/monitoring-values.yaml.tftpl", {
    host          = module.network.fqdn
    email         = var.email
    email_enabled = nonsensitive(var.smtp_password != "")
    alerts        = file("${path.module}/platform/alerts.yaml")
  })

  secrets = concat(
    # Mot de passe de la base, un par environnement
    [for env, password in random_password.db : {
      apiVersion = "v1"
      kind       = "Secret"
      metadata   = { name = "taskflow-db", namespace = env }
      stringData = { username = "taskflow", password = password.result }
    }],
    [
      {
        apiVersion = "v1"
        kind       = "Secret"
        metadata   = { name = "grafana-admin", namespace = "monitoring" }
        stringData = { admin-user = "admin", admin-password = random_password.grafana.result }
      },
      {
        apiVersion = "v1"
        kind       = "Secret"
        metadata   = { name = "alertmanager-smtp", namespace = "monitoring" }
        stringData = { password = var.smtp_password }
      },
    ]
  )

  manifests = {
    "taskflow-00-namespaces.yaml" = file("${path.module}/platform/namespaces.yaml")
    "taskflow-01-secrets.yaml"    = join("\n---\n", [for s in local.secrets : yamlencode(s)])
    "taskflow-02-traefik.yaml" = templatefile("${path.module}/platform/traefik.yaml.tftpl", {
      host  = module.network.fqdn
      email = var.email
    })
    "taskflow-03-monitoring.yaml" = yamlencode({
      apiVersion = "helm.cattle.io/v1"
      kind       = "HelmChart"
      metadata   = { name = "monitoring", namespace = "kube-system" }
      spec = {
        chart           = "oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack"
        version         = "96.14.1"
        targetNamespace = "monitoring"
        valuesContent   = local.monitoring_values
      }
    })
    "taskflow-04-logs.yaml" = file("${path.module}/platform/logs.yaml")
    "taskflow-05-dashboard.yaml" = yamlencode({
      apiVersion = "v1"
      kind       = "ConfigMap"
      metadata = {
        name      = "dashboard-taskflow"
        namespace = "monitoring"
        labels    = { grafana_dashboard = "1" }
      }
      data = { "taskflow.json" = file("${path.module}/platform/dashboard.json") }
    })
  }
}
