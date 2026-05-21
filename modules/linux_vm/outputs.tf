# =============================================================================
# modules/linux_vm/outputs.tf
# =============================================================================
# Outputs from the linux_vm module.
#
# IMPORTANT: vm1_private_ip and vm2_private_ip are consumed by the
# app_gateway module to register VMs into backend pools.
# This creates a dependency: linux_vm module must complete BEFORE
# app_gateway can register the backend IPs.
# Terraform handles this automatically via the dependency graph.
# =============================================================================

output "vm1_name" {
  description = "Name of the first Linux virtual machine."
  value       = azurerm_linux_virtual_machine.vm1.name
}

output "vm2_name" {
  description = "Name of the second Linux virtual machine."
  value       = azurerm_linux_virtual_machine.vm2.name
}

output "vm1_private_ip" {
  description = "Private IP address of VM1. Used by App Gateway Backend Pool 1."
  value       = azurerm_network_interface.nic1.private_ip_address
}

output "vm2_private_ip" {
  description = "Private IP address of VM2. Used by App Gateway Backend Pool 2."
  value       = azurerm_network_interface.nic2.private_ip_address
}

output "vm1_id" {
  description = "Full resource ID of VM1."
  value       = azurerm_linux_virtual_machine.vm1.id
}

output "vm2_id" {
  description = "Full resource ID of VM2."
  value       = azurerm_linux_virtual_machine.vm2.id
}

output "nsg_id" {
  description = "Resource ID of the Network Security Group attached to both VMs."
  value       = azurerm_network_security_group.vm_nsg.id
}
