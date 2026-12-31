variable "location" {
  description = "Région Azure autorisée par l'abonnement étudiant"
  type        = string
}

variable "vm_size" {
  description = "Taille de la machine virtuelle (4 Go de RAM minimum)"
  type        = string
  default     = "Standard_B2as_v2"
}

variable "email" {
  description = "Adresse qui reçoit les alertes et les avis Let's Encrypt"
  type        = string
}

variable "smtp_password" {
  description = "Mot de passe d'application Gmail pour l'envoi des alertes (vide = pas d'e-mail)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "k3s_version" {
  description = "Version de K3s"
  type        = string
  default     = "v1.36.8+k3s1"
}

variable "auto_shutdown_time" {
  description = "Arrêt automatique chaque soir, pour économiser le crédit (HHMM)"
  type        = string
  default     = "2300"
}
