# =============================================================================
# modules/network/variables.tf
# =============================================================================
# Input variables for the network module.
# =============================================================================

variable "resource_group_name" {
  description = "Name of the Resource Group in which to create network resources."
  type        = string
}

variable "location" {
  description = "Azure region for all network resources."
  type        = string
}

variable "vnet_name" {
  description = "Name of the Virtual Network."
  type        = string
}

variable "vnet_address_space" {
  description = "List of CIDR blocks for the VNet address space (e.g., ['192.10.0.0/16'])."
  type        = list(string)
}

variable "appgw_subnet_name" {
  description = "Name of the Application Gateway dedicated subnet."
  type        = string
}

variable "appgw_subnet_prefix" {
  description = "CIDR range for the Application Gateway subnet (e.g., '192.10.0.0/24')."
  type        = string
}

variable "app_subnet_name" {
  description = "Name of the backend application subnet used by VMs."
  type        = string
}

variable "app_subnet_prefix" {
  description = "CIDR range for the backend application subnet (e.g., '192.10.1.0/24')."
  type        = string
}

variable "environment" {
  description = "Environment label for resource tags."
  type        = string
}

variable "project_name" {
  description = "Project name for resource tags."
  type        = string
}
