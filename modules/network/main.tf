# =============================================================================
# modules/network/main.tf
# =============================================================================
# PURPOSE:
#   Creates the Virtual Network (VNet) and TWO subnets:
#     1. appgw-subnet  — dedicated to the Azure Application Gateway
#     2. app-subnet    — used by the backend Linux VMs
#
# WHY WE NEED A VNET:
#   A VNet is Azure's private network. Resources inside the same VNet can
#   communicate using private IPs without going through the internet.
#
# IMPORTANT NOTE ABOUT appgw-subnet:
#   Azure Application Gateway REQUIRES its own dedicated subnet.
#   No other resources (VMs, databases, etc.) should be placed in this subnet.
#   The subnet size must be at least /24 for WAF_v2 to function correctly.
# =============================================================================

# -------------------------------------------------------
# Virtual Network
# -------------------------------------------------------
# The VNet is the top-level private network in Azure.
# All subnets and resources exist inside this VNet.
# Address space 192.10.0.0/16 gives us 65,536 private IP addresses to work with.
# -------------------------------------------------------

resource "azurerm_virtual_network" "this" {
  name                = var.vnet_name
  location            = var.location
  resource_group_name = var.resource_group_name

  # The overall IP range of the VNet
  # /16 means the first 16 bits are fixed → 192.10.x.x
  address_space = var.vnet_address_space

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# Subnet 1: Application Gateway Subnet (appgw-subnet)
# -------------------------------------------------------
# ⚠️  IMPORTANT: This subnet is EXCLUSIVELY for the Application Gateway.
#     Azure mandates that no other resource type is placed here.
#     The Application Gateway uses this subnet to deploy its internal
#     infrastructure (load balancer nodes, WAF instances, etc.).
#
# Address range: 192.10.0.0/24 → 256 IPs (Azure reserves 5, leaving 251)
# -------------------------------------------------------

resource "azurerm_subnet" "appgw_subnet" {
  name                 = var.appgw_subnet_name          # "appgw-subnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.appgw_subnet_prefix]      # ["192.10.0.0/24"]
}

# -------------------------------------------------------
# Subnet 2: Application Subnet (app-subnet)
# -------------------------------------------------------
# This subnet holds the backend Linux VMs.
# VMs in this subnet get private IPs (e.g., 192.10.1.4, 192.10.1.5).
# The NAT Gateway will be associated with this subnet so VMs can
# reach the internet for outbound traffic.
#
# Address range: 192.10.1.0/24 → 256 IPs
# -------------------------------------------------------

resource "azurerm_subnet" "app_subnet" {
  name                 = var.app_subnet_name            # "app-subnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.app_subnet_prefix]        # ["192.10.1.0/24"]
}
