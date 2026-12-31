locals {
  name = "taskflow"
  tags = { projet = "devops-emsi", gere_par = "terraform" }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

# Suffixe aléatoire : le nom DNS doit être unique dans la région
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

module "network" {
  source = "./modules/network"

  name                = local.name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  dns_label           = "${local.name}-${random_string.suffix.result}"
  open_ports          = { http = 80, https = 443, kubernetes = 6443 }
  tags                = local.tags
}

module "vm" {
  source = "./modules/k3s-vm"

  name                = local.name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  size                = var.vm_size
  subnet_id           = module.network.subnet_id
  public_ip_id        = module.network.public_ip_id
  auto_shutdown_time  = var.auto_shutdown_time
  tags                = local.tags

  k3s_version = var.k3s_version
  host        = module.network.fqdn
  manifests   = local.manifests
}
