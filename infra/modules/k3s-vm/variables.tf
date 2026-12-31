variable "name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "size" { type = string }
variable "subnet_id" { type = string }
variable "public_ip_id" { type = string }
variable "auto_shutdown_time" { type = string }
variable "tags" { type = map(string) }
variable "k3s_version" { type = string }
variable "host" { type = string }

variable "manifests" {
  description = "Fichiers Kubernetes appliqués par K3s au démarrage (nom => contenu)"
  type        = map(string)
  sensitive   = true
}
