output "host" {
  value = module.network.fqdn
}

output "resource_group" {
  value = azurerm_resource_group.main.name
}

output "vm_name" {
  value = module.vm.name
}

output "grafana_password" {
  value     = random_password.grafana.result
  sensitive = true
}
