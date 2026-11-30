# The app pipeline needs these three names.
output "resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "acr_name" {
  value = azurerm_container_registry.this.name
}

output "acr_login_server" {
  value = azurerm_container_registry.this.login_server
}

output "container_app_name" {
  value = azurerm_container_app.this.name
}

# Give this identity AcrPull on the registry in the portal (role assignments are manual).
output "app_identity_name" {
  value = azurerm_user_assigned_identity.app.name
}

output "container_app_url" {
  value = "https://${azurerm_container_app.this.ingress[0].fqdn}"
}
