# =============================================================================
# modules/resource_group/outputs.tf
# =============================================================================
# Outputs from the resource_group module.
# These values are consumed by other modules (network, nat_gateway, etc.)
# through the root main.tf:  module.resource_group.<output_name>
# =============================================================================

output "resource_group_name" {
  description = "The name of the created Resource Group."
  value       = azurerm_resource_group.this.name
}

output "resource_group_location" {
  description = "The Azure region of the created Resource Group."
  value       = azurerm_resource_group.this.location
}

output "resource_group_id" {
  description = "The full Azure Resource ID of the Resource Group."
  value       = azurerm_resource_group.this.id
}
