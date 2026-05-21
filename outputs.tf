# =============================================================================
# outputs.tf  (Root Module)
# =============================================================================
# Outputs expose important values after "terraform apply" completes.
# They appear in the terminal and can be used by other Terraform workspaces
# via "terraform_remote_state" data source.
#
# Think of outputs as the "results" of your infrastructure deployment.
# =============================================================================

# ----------------------------
# Resource Group
# ----------------------------

output "resource_group_name" {
  description = "Name of the deployed Azure Resource Group."
  value       = module.resource_group.resource_group_name
}

output "resource_group_location" {
  description = "Azure region where the Resource Group was created."
  value       = module.resource_group.resource_group_location
}

# ----------------------------
# Virtual Network & Subnets
# ----------------------------

output "vnet_name" {
  description = "Name of the Virtual Network."
  value       = module.network.vnet_name
}

output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = module.network.vnet_id
}

output "appgw_subnet_id" {
  description = "Resource ID of the Application Gateway subnet."
  value       = module.network.appgw_subnet_id
}

output "app_subnet_id" {
  description = "Resource ID of the backend application subnet."
  value       = module.network.app_subnet_id
}

# ----------------------------
# NAT Gateway
# ----------------------------

output "nat_gateway_name" {
  description = "Name of the NAT Gateway."
  value       = module.nat_gateway.nat_gateway_name
}

output "nat_public_ip_address" {
  description = "Public IP address assigned to the NAT Gateway (used for outbound traffic from VMs)."
  value       = module.nat_gateway.nat_public_ip_address
}

# ----------------------------
# Application Gateway
# ----------------------------

output "appgw_name" {
  description = "Name of the Application Gateway."
  value       = module.app_gateway.appgw_name
}

output "appgw_public_ip_address" {
  description = "Public IP address of the Application Gateway frontend (DNS records should point here)."
  value       = module.app_gateway.appgw_public_ip_address
}

# ----------------------------
# Linux Virtual Machines
# ----------------------------

output "vm1_private_ip" {
  description = "Private IP address of VM1 (Backend Pool 1 — app1.aasikdevops.website)."
  value       = module.linux_vm.vm1_private_ip
}

output "vm2_private_ip" {
  description = "Private IP address of VM2 (Backend Pool 2 — app2.aasikdevops.website)."
  value       = module.linux_vm.vm2_private_ip
}

output "vm1_name" {
  description = "Name of the first Linux virtual machine."
  value       = module.linux_vm.vm1_name
}

output "vm2_name" {
  description = "Name of the second Linux virtual machine."
  value       = module.linux_vm.vm2_name
}
