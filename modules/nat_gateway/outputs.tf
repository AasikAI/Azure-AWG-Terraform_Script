# =============================================================================
# modules/nat_gateway/outputs.tf
# =============================================================================
# Outputs from the nat_gateway module.
# =============================================================================

output "nat_gateway_name" {
  description = "Name of the NAT Gateway."
  value       = azurerm_nat_gateway.this.name
}

output "nat_gateway_id" {
  description = "Full resource ID of the NAT Gateway."
  value       = azurerm_nat_gateway.this.id
}

output "nat_public_ip_address" {
  description = "The allocated Static Public IP address used for outbound NAT traffic."
  value       = azurerm_public_ip.nat_pip.ip_address
}

output "nat_public_ip_id" {
  description = "Resource ID of the NAT Gateway public IP."
  value       = azurerm_public_ip.nat_pip.id
}
