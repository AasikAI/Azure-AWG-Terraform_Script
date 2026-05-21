# =============================================================================
# provider.tf
# =============================================================================
# This file tells Terraform:
#   1. Which cloud provider to use (Azure via azurerm)
#   2. Which version of the provider to use
#   3. How to authenticate / configure the provider
#
# The "terraform" block locks the provider version so every team member
# uses the same provider, preventing unexpected breaking changes.
# =============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=4.71.0"
    }
  }
}

# Configure the Microsoft Azure Provider
# resource_provider_registrations = "none" means Terraform will NOT try to
# auto-register Azure Resource Providers (e.g., Microsoft.Network).
# This is useful in environments where the service principal has limited
# permissions and resource providers are already registered manually.
provider "azurerm" {
  resource_provider_registrations = "none"
  features {}

  # Uncomment and fill in if you are NOT using az login / environment variables:
  # subscription_id = var.subscription_id
  # client_id       = var.client_id
  # client_secret   = var.client_secret
  # tenant_id       = var.tenant_id
}
