# =============================================================================
# modules/app_gateway/variables.tf
# =============================================================================
# Input variables for the app_gateway module.
# =============================================================================

variable "resource_group_name" {
  description = "Name of the Resource Group in which to create App Gateway resources."
  type        = string
}

variable "location" {
  description = "Azure region for all App Gateway resources."
  type        = string
}

variable "appgw_name" {
  description = "Name of the Azure Application Gateway resource."
  type        = string
}

variable "appgw_public_ip_name" {
  description = "Name of the Static Standard Public IP for the Application Gateway frontend."
  type        = string
}

variable "appgw_sku_name" {
  description = "SKU name for the Application Gateway (e.g., WAF_v2)."
  type        = string
  default     = "WAF_v2"
}

variable "appgw_sku_tier" {
  description = "SKU tier for the Application Gateway. Must match sku_name for WAF_v2."
  type        = string
  default     = "WAF_v2"
}

variable "appgw_capacity" {
  description = "Number of Application Gateway scale units (instances). Minimum 1."
  type        = number
  default     = 1
}

variable "appgw_subnet_id" {
  description = "Resource ID of the dedicated Application Gateway subnet (appgw-subnet)."
  type        = string
}

variable "app1_domain" {
  description = "Hostname for the first multi-site listener (e.g., app1.aasikdevops.website)."
  type        = string
}

variable "app2_domain" {
  description = "Hostname for the second multi-site listener (e.g., app2.aasikdevops.website)."
  type        = string
}

variable "vm1_private_ip" {
  description = "Private IP of VM1 to register in Backend Pool 1."
  type        = string
}

variable "vm2_private_ip" {
  description = "Private IP of VM2 to register in Backend Pool 2."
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
