# =============================================================================
# modules/app_gateway/outputs.tf
# =============================================================================
# Outputs from the app_gateway module.
# =============================================================================

output "appgw_name" {
  description = "Name of the Application Gateway."
  value       = azurerm_application_gateway.this.name
}

output "appgw_id" {
  description = "Full resource ID of the Application Gateway."
  value       = azurerm_application_gateway.this.id
}

output "appgw_public_ip_address" {
  description = "The public IP address of the Application Gateway frontend. Point your DNS A records here."
  value       = azurerm_public_ip.appgw_pip.ip_address
}

output "appgw_public_ip_id" {
  description = "Resource ID of the Application Gateway public IP."
  value       = azurerm_public_ip.appgw_pip.id
}
