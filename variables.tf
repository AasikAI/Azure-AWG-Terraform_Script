# =============================================================================
# variables.tf  (Root Module)
# =============================================================================
# Root-level variables act as the single source of truth for the entire project.
# Values are supplied via terraform.tfvars (never hard-code secrets here).
#
# Naming convention used throughout this project:
#   var.<resource>_<attribute>   e.g. var.vnet_address_space
# =============================================================================

# -----------------------------------------------------------------------------
# General / Global
# -----------------------------------------------------------------------------

variable "location" {
  description = "Azure region where all resources will be deployed."
  type        = string
  default     = "Central India"
}

variable "environment" {
  description = "Deployment environment tag (e.g. dev, staging, prod). Used to tag resources."
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Short project name used as a prefix in all resource names."
  type        = string
  default     = "awg"
}

# -----------------------------------------------------------------------------
# Resource Group
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  description = "Name of the Azure Resource Group that will hold all resources."
  type        = string
  default     = "awg-rg"
}

# -----------------------------------------------------------------------------
# Virtual Network
# -----------------------------------------------------------------------------

variable "vnet_name" {
  description = "Name of the Azure Virtual Network (VNet)."
  type        = string
  default     = "awg-vnet"
}

variable "vnet_address_space" {
  description = "CIDR address space for the VNet. Must be large enough to accommodate all subnets."
  type        = list(string)
  default     = ["192.10.0.0/16"]
}

# -----------------------------------------------------------------------------
# Subnets
# -----------------------------------------------------------------------------

variable "appgw_subnet_name" {
  description = "Name of the subnet dedicated to the Azure Application Gateway."
  type        = string
  default     = "appgw-subnet"
}

variable "appgw_subnet_prefix" {
  description = "CIDR range for the Application Gateway subnet."
  type        = string
  default     = "192.10.0.0/24"
}

variable "app_subnet_name" {
  description = "Name of the subnet used by the backend Linux virtual machines."
  type        = string
  default     = "app-subnet"
}

variable "app_subnet_prefix" {
  description = "CIDR range for the backend application subnet."
  type        = string
  default     = "192.10.1.0/24"
}

# -----------------------------------------------------------------------------
# NAT Gateway
# -----------------------------------------------------------------------------

variable "nat_gateway_name" {
  description = "Name of the NAT Gateway resource."
  type        = string
  default     = "awg-nat-gateway"
}

variable "nat_public_ip_name" {
  description = "Name of the Static Standard Public IP attached to the NAT Gateway."
  type        = string
  default     = "awg-nat-pip"
}

# -----------------------------------------------------------------------------
# Application Gateway
# -----------------------------------------------------------------------------

variable "appgw_name" {
  description = "Name of the Azure Application Gateway."
  type        = string
  default     = "awg-appgw"
}

variable "appgw_public_ip_name" {
  description = "Name of the Static Standard Public IP attached to the Application Gateway."
  type        = string
  default     = "awg-appgw-pip"
}

variable "appgw_sku_name" {
  description = "SKU name for the Application Gateway. WAF_v2 enables Web Application Firewall."
  type        = string
  default     = "WAF_v2"
}

variable "appgw_sku_tier" {
  description = "SKU tier for the Application Gateway."
  type        = string
  default     = "WAF_v2"
}

variable "appgw_capacity" {
  description = "Number of Application Gateway instances (scale units). Minimum 1 for WAF_v2."
  type        = number
  default     = 1
}

# Multi-site listener domains
variable "app1_domain" {
  description = "Fully-qualified domain name for the first application listener (app1)."
  type        = string
  default     = "app1.aasikdevops.website"
}

variable "app2_domain" {
  description = "Fully-qualified domain name for the second application listener (app2)."
  type        = string
  default     = "app2.aasikdevops.website"
}

# -----------------------------------------------------------------------------
# Linux Virtual Machines
# -----------------------------------------------------------------------------

variable "vm_size" {
  description = "Azure VM size. Standard_D2s_v3 is a D-series, cost-effective SKU."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "admin_username" {
  description = "Admin username for the Linux VMs. Avoid 'admin' or 'root'."
  type        = string
  default     = "azureuser"
}

variable "admin_password" {
  description = "Admin password for the Linux VMs. Must meet Azure complexity requirements."
  type        = string
  sensitive   = true   # Terraform will mask this value in logs
  default     = "P@ssword1234!"
}

variable "vm1_name" {
  description = "Name of the first Linux virtual machine (routes to Backend Pool 1)."
  type        = string
  default     = "app1-vm"
}

variable "vm2_name" {
  description = "Name of the second Linux virtual machine (routes to Backend Pool 2)."
  type        = string
  default     = "app2-vm"
}

variable "vm_image_publisher" {
  description = "Publisher of the VM image. Canonical publishes Ubuntu images."
  type        = string
  default     = "Canonical"
}

variable "vm_image_offer" {
  description = "The specific Ubuntu image offer from Canonical."
  type        = string
  default     = "0001-com-ubuntu-server-jammy"
}

variable "vm_image_sku" {
  description = "Ubuntu 22.04 LTS (Jammy Jellyfish) — the latest Long-Term Support release."
  type        = string
  default     = "22_04-lts-gen2"
}

variable "vm_image_version" {
  description = "Use 'latest' to always pull the most recent patched image."
  type        = string
  default     = "latest"
}

variable "nsg_name" {
  description = "Name of the Network Security Group attached to both VMs."
  type        = string
  default     = "awg-vm-nsg"
}
