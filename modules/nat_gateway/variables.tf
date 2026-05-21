# =============================================================================
# modules/nat_gateway/variables.tf
# =============================================================================
# Input variables for the nat_gateway module.
# =============================================================================

variable "resource_group_name" {
  description = "Name of the Resource Group in which to create NAT Gateway resources."
  type        = string
}

variable "location" {
  description = "Azure region for all NAT Gateway resources."
  type        = string
}

variable "nat_gateway_name" {
  description = "Name of the NAT Gateway resource."
  type        = string
}

variable "nat_public_ip_name" {
  description = "Name of the Static Standard Public IP associated with the NAT Gateway."
  type        = string
}

variable "app_subnet_id" {
  description = "Resource ID of the app-subnet. The NAT Gateway will be associated with this subnet."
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
