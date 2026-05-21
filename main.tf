# =============================================================================
# main.tf  (Root Module)
# =============================================================================
# This is the ORCHESTRATOR file. It calls each custom module in the correct
# order, passing outputs from one module as inputs to another.
#
# Module call order (dependency chain):
#   resource_group  →  network  →  nat_gateway
#                              →  app_gateway
#                              →  linux_vm
#
# Each "module" block references a folder under ./modules/<name>.
# Terraform reads all .tf files inside that folder automatically.
# =============================================================================

# -------------------------------------------------------
# MODULE 1: Resource Group
# -------------------------------------------------------
# A Resource Group is a logical container for all Azure resources.
# Everything in this project lives inside this single resource group.
# It must be created FIRST because all other resources reference it.
# -------------------------------------------------------

module "resource_group" {
  source = "./modules/resource_group"

  # Pass in the name and region from root variables
  resource_group_name = var.resource_group_name
  location            = var.location
  environment         = var.environment
  project_name        = var.project_name
}

# -------------------------------------------------------
# MODULE 2: Network  (VNet + Subnets)
# -------------------------------------------------------
# Creates the Virtual Network and TWO subnets:
#   - appgw-subnet  → for the Application Gateway
#   - app-subnet    → for the backend Linux VMs
#
# The network must exist before NAT Gateway, App Gateway, and VMs
# because those resources need subnet IDs to attach to.
# -------------------------------------------------------

module "network" {
  source = "./modules/network"

  # Location and resource group come from the resource_group module output
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location

  # VNet settings
  vnet_name          = var.vnet_name
  vnet_address_space = var.vnet_address_space

  # Subnet settings
  appgw_subnet_name   = var.appgw_subnet_name
  appgw_subnet_prefix = var.appgw_subnet_prefix
  app_subnet_name     = var.app_subnet_name
  app_subnet_prefix   = var.app_subnet_prefix

  environment  = var.environment
  project_name = var.project_name
}

# -------------------------------------------------------
# MODULE 3: NAT Gateway
# -------------------------------------------------------
# The NAT Gateway gives backend VMs (which have NO public IP) a way to
# reach the internet for package updates, etc.
# It is associated with the app-subnet.
#
# Traffic flow for outbound:
#   VM (private IP)  →  app-subnet  →  NAT Gateway  →  Internet
# -------------------------------------------------------

module "nat_gateway" {
  source = "./modules/nat_gateway"

  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location

  nat_gateway_name   = var.nat_gateway_name
  nat_public_ip_name = var.nat_public_ip_name

  # NAT Gateway must be associated with the app-subnet ID
  app_subnet_id = module.network.app_subnet_id

  environment  = var.environment
  project_name = var.project_name
}

# -------------------------------------------------------
# MODULE 4: Application Gateway
# -------------------------------------------------------
# The Application Gateway (WAF_v2) is the entry point for all inbound
# HTTP traffic from the internet.
#
# It uses MULTI-SITE listeners to route based on the Host header:
#   app1.aasikdevops.website  →  Backend Pool 1
#   app2.aasikdevops.website  →  Backend Pool 2
#
# Traffic flow for inbound:
#   Internet  →  App Gateway Public IP  →  Listener (domain match)
#            →  Routing Rule  →  Backend Pool  →  VM private IP
# -------------------------------------------------------

module "app_gateway" {
  source = "./modules/app_gateway"

  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location

  appgw_name           = var.appgw_name
  appgw_public_ip_name = var.appgw_public_ip_name
  appgw_sku_name       = var.appgw_sku_name
  appgw_sku_tier       = var.appgw_sku_tier
  appgw_capacity       = var.appgw_capacity

  # App Gateway must be placed in the dedicated appgw-subnet
  appgw_subnet_id = module.network.appgw_subnet_id

  # Domain names for multi-site listeners
  app1_domain = var.app1_domain
  app2_domain = var.app2_domain

  # Backend VM private IPs — these come from the linux_vm module
  # NOTE: App Gateway backend pools store these IPs.
  # We pass them as outputs from the linux_vm module below.
  vm1_private_ip = module.linux_vm.vm1_private_ip
  vm2_private_ip = module.linux_vm.vm2_private_ip

  environment  = var.environment
  project_name = var.project_name
}

# -------------------------------------------------------
# MODULE 5: Linux Virtual Machines
# -------------------------------------------------------
# Creates TWO Ubuntu 22.04 LTS VMs in the app-subnet.
# Neither VM has a public IP — all access goes through:
#   - Inbound  → Application Gateway
#   - Outbound → NAT Gateway
#
# An NSG is attached to each NIC allowing port 22 (SSH) and port 80 (HTTP).
# -------------------------------------------------------

module "linux_vm" {
  source = "./modules/linux_vm"

  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location

  # Both VMs go into app-subnet
  app_subnet_id = module.network.app_subnet_id

  # VM configuration
  vm_size        = var.vm_size
  admin_username = var.admin_username
  admin_password = var.admin_password
  vm1_name       = var.vm1_name
  vm2_name       = var.vm2_name

  # OS image — Ubuntu 22.04 LTS
  vm_image_publisher = var.vm_image_publisher
  vm_image_offer     = var.vm_image_offer
  vm_image_sku       = var.vm_image_sku
  vm_image_version   = var.vm_image_version

  nsg_name     = var.nsg_name
  environment  = var.environment
  project_name = var.project_name
}
