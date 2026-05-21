# =============================================================================
# modules/network/outputs.tf
# =============================================================================
# Outputs from the network module consumed by nat_gateway, app_gateway,
# and linux_vm modules via the root main.tf.
# =============================================================================

output "vnet_name" {
  description = "Name of the Virtual Network."
  value       = azurerm_virtual_network.this.name
}

output "vnet_id" {
  description = "Full resource ID of the Virtual Network."
  value       = azurerm_virtual_network.this.id
}

output "appgw_subnet_id" {
  description = "Resource ID of the Application Gateway subnet (appgw-subnet)."
  value       = azurerm_subnet.appgw_subnet.id
}

output "appgw_subnet_name" {
  description = "Name of the Application Gateway subnet."
  value       = azurerm_subnet.appgw_subnet.name
}

output "app_subnet_id" {
  description = "Resource ID of the backend application subnet (app-subnet)."
  value       = azurerm_subnet.app_subnet.id
}

output "app_subnet_name" {
  description = "Name of the backend application subnet."
  value       = azurerm_subnet.app_subnet.name
}
