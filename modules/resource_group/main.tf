# =============================================================================
# modules/resource_group/main.tf
# =============================================================================
# PURPOSE:
#   Creates an Azure Resource Group — the logical container that holds ALL
#   other Azure resources in this project.
#
# WHY WE NEED IT:
#   Every Azure resource MUST belong to a resource group. It acts like a
#   folder/project in Azure. Deleting the resource group deletes everything
#   inside it — very useful for cleanup after testing.
# =============================================================================

resource "azurerm_resource_group" "this" {
  # Name of the resource group (e.g., "awg-rg")
  name = var.resource_group_name

  # Azure region where the resource group is created (e.g., "Central India")
  location = var.location

  # Tags help you organise, filter, and track costs in Azure Portal
  tags = {
    environment  = var.environment
    project      = var.project_name
    managed_by   = "terraform"
  }
}
