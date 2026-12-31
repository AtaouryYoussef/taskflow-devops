output "subnet_id" {
  # Attend que le pare-feu soit attaché avant de créer la machine
  value      = azurerm_subnet.this.id
  depends_on = [azurerm_subnet_network_security_group_association.this]
}

output "public_ip_id" {
  value = azurerm_public_ip.this.id
}

output "fqdn" {
  value = azurerm_public_ip.this.fqdn
}
