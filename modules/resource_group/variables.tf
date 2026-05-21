# =============================================================================
# modules/resource_group/variables.tf
# =============================================================================
# Input variables for the resource_group module.
# The root main.tf passes values into these variables when calling this module.
# =============================================================================

variable "resource_group_name" {
  description = "Name of the Azure Resource Group to create."
  type        = string
}

variable "location" {
  description = "Azure region where the Resource Group will be created (e.g., 'Central India')."
  type        = string
}

variable "environment" {
  description = "Environment label used in resource tags (e.g., dev, staging, prod)."
  type        = string
}

variable "project_name" {
  description = "Project name label used in resource tags."
  type        = string
}
