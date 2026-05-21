# =============================================================================
# modules/linux_vm/variables.tf
# =============================================================================
# Input variables for the linux_vm module.
# =============================================================================

variable "resource_group_name" {
  description = "Name of the Resource Group in which to create the VMs."
  type        = string
}

variable "location" {
  description = "Azure region for all VM resources."
  type        = string
}

variable "app_subnet_id" {
  description = "Resource ID of the app-subnet where both VMs will be placed."
  type        = string
}

variable "vm_size" {
  description = "Azure VM size (e.g., Standard_D2s_v3 — D-series, cost-effective)."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "admin_username" {
  description = "Admin username for SSH login on both VMs."
  type        = string
  default     = "azureuser"
}

variable "admin_password" {
  description = "Admin password for both VMs. Must meet Azure complexity requirements. Mark as sensitive."
  type        = string
  sensitive   = true
}

variable "vm1_name" {
  description = "Name of the first Linux VM (Backend Pool 1)."
  type        = string
  default     = "app1-vm"
}

variable "vm2_name" {
  description = "Name of the second Linux VM (Backend Pool 2)."
  type        = string
  default     = "app2-vm"
}

variable "vm_image_publisher" {
  description = "Image publisher (e.g., Canonical for Ubuntu)."
  type        = string
  default     = "Canonical"
}

variable "vm_image_offer" {
  description = "Image offer (e.g., 0001-com-ubuntu-server-jammy)."
  type        = string
  default     = "0001-com-ubuntu-server-jammy"
}

variable "vm_image_sku" {
  description = "Image SKU (e.g., 22_04-lts-gen2 for Ubuntu 22.04 LTS Gen2)."
  type        = string
  default     = "22_04-lts-gen2"
}

variable "vm_image_version" {
  description = "Image version. Use 'latest' to get the most recent patched image."
  type        = string
  default     = "latest"
}

variable "nsg_name" {
  description = "Name of the Network Security Group to attach to both VM NICs."
  type        = string
  default     = "awg-vm-nsg"
}

variable "environment" {
  description = "Environment label for resource tags."
  type        = string
}

variable "project_name" {
  description = "Project name for resource tags."
  type        = string
}
