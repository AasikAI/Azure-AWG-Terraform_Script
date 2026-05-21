# =============================================================================
# modules/nat_gateway/main.tf
# =============================================================================
# PURPOSE:
#   Creates an Azure NAT Gateway and associates it with the app-subnet.
#   This allows backend VMs (which have NO public IP) to reach the internet
#   for tasks like: apt update, downloading packages, calling APIs, etc.
#
# HOW NAT GATEWAY WORKS:
#   When a VM in app-subnet sends a packet to the internet:
#     1. The packet leaves the VM with a private IP source (e.g. 192.10.1.4)
#     2. The NAT Gateway intercepts it at the subnet boundary
#     3. NAT Gateway translates the source IP → its own Static Public IP
#     4. The packet goes out to the internet from that public IP
#     5. Responses come back to the public IP → NAT Gateway translates back
#        → delivers to the original VM
#
#   Inbound traffic from internet does NOT go through NAT Gateway.
#   Inbound traffic goes through the Application Gateway instead.
# =============================================================================

# -------------------------------------------------------
# Public IP for NAT Gateway
# -------------------------------------------------------
# A Static Standard Public IP is required for NAT Gateway.
# "Static" means the IP never changes between restarts — important for
# allow-listing in external firewalls or third-party APIs.
# "Standard" SKU is required by NAT Gateway (Basic SKU is not supported).
# -------------------------------------------------------

resource "azurerm_public_ip" "nat_pip" {
  name                = var.nat_public_ip_name          # e.g., "awg-nat-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"   # IP is permanently assigned (never changes)
  sku                 = "Standard" # Required SKU for NAT Gateway

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
    purpose     = "nat-gateway-outbound"
  }
}

# -------------------------------------------------------
# NAT Gateway Resource
# -------------------------------------------------------
# The NAT Gateway itself. It must reference the Public IP above.
# idle_timeout_in_minutes: how long to keep a flow alive with no traffic.
# 10 minutes is the default and works well for most workloads.
# -------------------------------------------------------

resource "azurerm_nat_gateway" "this" {
  name                    = var.nat_gateway_name        # e.g., "awg-nat-gateway"
  location                = var.location
  resource_group_name     = var.resource_group_name
  sku_name                = "Standard"                  # Only Standard SKU exists for NAT GW
  idle_timeout_in_minutes = 10

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# Associate NAT Gateway ↔ Public IP
# -------------------------------------------------------
# The Public IP must be explicitly linked to the NAT Gateway.
# This tells Azure which outbound IP to use for SNAT (Source NAT).
# -------------------------------------------------------

resource "azurerm_nat_gateway_public_ip_association" "this" {
  nat_gateway_id       = azurerm_nat_gateway.this.id
  public_ip_address_id = azurerm_public_ip.nat_pip.id
}

# -------------------------------------------------------
# Associate NAT Gateway ↔ app-subnet
# -------------------------------------------------------
# This is the KEY step that makes NAT Gateway work.
# Without this association, the subnet's VMs won't use the NAT Gateway
# for outbound traffic — they'd have no internet access at all.
# -------------------------------------------------------

resource "azurerm_subnet_nat_gateway_association" "this" {
  subnet_id      = var.app_subnet_id                    # ID of the app-subnet
  nat_gateway_id = azurerm_nat_gateway.this.id
}
