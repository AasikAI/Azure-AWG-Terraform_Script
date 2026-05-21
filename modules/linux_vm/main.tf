# =============================================================================
# modules/linux_vm/main.tf
# =============================================================================
# PURPOSE:
#   Creates TWO Ubuntu 22.04 LTS Linux virtual machines in the app-subnet.
#
#   Each VM gets:
#     - A Network Interface Card (NIC) with a private IP only
#     - The NIC is placed in the app-subnet
#     - A Network Security Group (NSG) allowing SSH (22) and HTTP (80)
#     - The NSG is associated with the NIC
#
# DESIGN DECISIONS:
#   - NO public IP on VMs → security best practice
#   - Inbound traffic comes through the Application Gateway
#   - Outbound traffic goes through the NAT Gateway
#   - Password auth is enabled for simplicity (use SSH keys in production)
#
# VM MAPPING:
#   VM1 (app1-vm) → Backend Pool 1 → app1.aasikdevops.website
#   VM2 (app2-vm) → Backend Pool 2 → app2.aasikdevops.website
# =============================================================================

# -------------------------------------------------------
# Network Security Group (NSG)
# -------------------------------------------------------
# An NSG is a firewall for Azure resources.
# It contains RULES that allow or deny traffic.
# We create ONE NSG and attach it to BOTH VM NICs.
#
# Rules defined here:
#   - Allow SSH (port 22)  → for remote admin access
#   - Allow HTTP (port 80) → for the Application Gateway to reach the VM
# -------------------------------------------------------

resource "azurerm_network_security_group" "vm_nsg" {
  name                = var.nsg_name                    # e.g., "awg-vm-nsg"
  location            = var.location
  resource_group_name = var.resource_group_name

  # ----------------------------------------------------------
  # Rule 1: Allow SSH (port 22)
  # ----------------------------------------------------------
  # priority: lower number = checked first (100 = high priority)
  # direction: "Inbound" = controls incoming traffic to VM
  # access: "Allow" = permit this traffic
  # source_address_prefix: "*" = from any IP (restrict in production!)
  # ----------------------------------------------------------
  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"          # any source port
    destination_port_range     = "22"         # SSH port
    source_address_prefix      = "*"          # from any IP (⚠️ restrict in production)
    destination_address_prefix = "*"          # to any IP on the VM
  }

  # ----------------------------------------------------------
  # Rule 2: Allow HTTP (port 80)
  # ----------------------------------------------------------
  # The Application Gateway forwards requests to the VM on port 80.
  # This rule ensures the VM's firewall allows it.
  # ----------------------------------------------------------
  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"         # HTTP port
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# Network Interface Card (NIC) — VM1
# -------------------------------------------------------
# A NIC connects a VM to the virtual network.
# Each VM must have at least one NIC.
# private_ip_address_allocation = "Dynamic" → Azure assigns a private IP
#   automatically from the subnet's address range.
# No public IP is assigned — VMs are private by design.
# -------------------------------------------------------

resource "azurerm_network_interface" "nic1" {
  name                = "${var.vm1_name}-nic"           # e.g., "app1-vm-nic"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.app_subnet_id   # place NIC in app-subnet
    private_ip_address_allocation = "Dynamic"           # Azure auto-assigns a private IP
    # No public_ip_address_id → VM has NO public IP (intentional!)
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# Network Interface Card (NIC) — VM2
# -------------------------------------------------------

resource "azurerm_network_interface" "nic2" {
  name                = "${var.vm2_name}-nic"           # e.g., "app2-vm-nic"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.app_subnet_id
    private_ip_address_allocation = "Dynamic"
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# NSG ↔ NIC Association — VM1
# -------------------------------------------------------
# Attaches the NSG (firewall rules) to VM1's NIC.
# Without this association, the NSG rules have no effect on the VM.
# -------------------------------------------------------

resource "azurerm_network_interface_security_group_association" "nic1_nsg" {
  network_interface_id      = azurerm_network_interface.nic1.id
  network_security_group_id = azurerm_network_security_group.vm_nsg.id
}

# -------------------------------------------------------
# NSG ↔ NIC Association — VM2
# -------------------------------------------------------

resource "azurerm_network_interface_security_group_association" "nic2_nsg" {
  network_interface_id      = azurerm_network_interface.nic2.id
  network_security_group_id = azurerm_network_security_group.vm_nsg.id
}

# -------------------------------------------------------
# Linux Virtual Machine 1  (app1-vm)
# -------------------------------------------------------
# This VM will serve traffic for app1.aasikdevops.website.
# The Application Gateway's Backend Pool 1 targets this VM's private IP.
#
# OS Disk:
#   storage_account_type = "Standard_LRS" → locally redundant standard SSD
#   caching              = "ReadWrite"    → balanced caching for OS disk
#
# Image: Ubuntu 22.04 LTS (Jammy Jellyfish) — latest Ubuntu LTS
#
# disable_password_authentication = false → allows password login
#   (In production, set this to true and use SSH public key instead)
# -------------------------------------------------------

resource "azurerm_linux_virtual_machine" "vm1" {
  name                = var.vm1_name                    # e.g., "app1-vm"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size                     # e.g., "Standard_D2s_v3"

  # Admin credentials
  admin_username                  = var.admin_username  # e.g., "azureuser"
  admin_password                  = var.admin_password  # set in tfvars
  disable_password_authentication = false               # allow password auth

  # Attach the NIC — this connects the VM to the VNet/subnet
  network_interface_ids = [azurerm_network_interface.nic1.id]

  # OS Disk configuration
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"   # Standard locally-redundant storage
  }

  # Ubuntu 22.04 LTS image
  source_image_reference {
    publisher = var.vm_image_publisher    # "Canonical"
    offer     = var.vm_image_offer        # "0001-com-ubuntu-server-jammy"
    sku       = var.vm_image_sku          # "22_04-lts-gen2"
    version   = var.vm_image_version      # "latest"
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
    role        = "backend-app1"          # helps identify the VM's purpose
  }
}

# -------------------------------------------------------
# Linux Virtual Machine 2  (app2-vm)
# -------------------------------------------------------
# This VM will serve traffic for app2.aasikdevops.website.
# The Application Gateway's Backend Pool 2 targets this VM's private IP.
# -------------------------------------------------------

resource "azurerm_linux_virtual_machine" "vm2" {
  name                = var.vm2_name                    # e.g., "app2-vm"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size

  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false

  network_interface_ids = [azurerm_network_interface.nic2.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = var.vm_image_publisher
    offer     = var.vm_image_offer
    sku       = var.vm_image_sku
    version   = var.vm_image_version
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
    role        = "backend-app2"
  }
}
