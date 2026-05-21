# 🚀 AWG Terraform — Azure Infrastructure with Custom Modules

A **beginner-friendly**, fully modular Terraform project that provisions a production-style Azure infrastructure in **Central India** using custom Terraform modules.

---

## 📋 Table of Contents

1. [Architecture Overview](#-architecture-overview)
2. [Traffic Flow Explained](#-traffic-flow-explained)
3. [Project Structure](#-project-structure)
4. [Module Reference](#-module-reference)
5. [Prerequisites](#-prerequisites)
6. [Step-by-Step Deployment](#-step-by-step-deployment)
7. [How Application Gateway Routing Works](#-how-application-gateway-routing-works)
8. [How NAT Gateway Outbound Works](#-how-nat-gateway-outbound-works)
9. [Variables Reference](#-variables-reference)
10. [Outputs Reference](#-outputs-reference)
11. [DNS Configuration](#-dns-configuration)
12. [Clean Up](#-clean-up)
13. [Production Hardening Tips](#-production-hardening-tips)

---

## 🏗 Architecture Overview

```
                          ┌──────────────────────────────────────────────────────┐
                          │                   AZURE — Central India              │
                          │                                                      │
                          │   Resource Group: awg-rg                            │
                          │                                                      │
                          │   VNet: awg-vnet  (192.10.0.0/16)                  │
                          │   ┌─────────────────────────────────────────────┐   │
                          │   │                                             │   │
                          │   │  appgw-subnet (192.10.0.0/24)              │   │
                          │   │  ┌──────────────────────────────────────┐  │   │
                          │   │  │   Application Gateway (WAF_v2)       │  │   │
                          │   │  │   Public IP: awg-appgw-pip (Static)  │  │   │
                          │   │  │                                      │  │   │
                          │   │  │  Listener 1: app1.aasikdevops.website│  │   │
                          │   │  │  Listener 2: app2.aasikdevops.website│  │   │
                          │   │  └──────────────────────────────────────┘  │   │
                          │   │                                             │   │
                          │   │  app-subnet (192.10.1.0/24)                │   │
                          │   │  ┌─────────────────┐  ┌────────────────┐  │   │
                          │   │  │  app1-vm (VM1)  │  │  app2-vm (VM2) │  │   │
                          │   │  │  Ubuntu 22.04   │  │  Ubuntu 22.04  │  │   │
                          │   │  │  Private IP only│  │  Private IP only│  │   │
                          │   │  │  NSG: 22, 80    │  │  NSG: 22, 80   │  │   │
                          │   │  └─────────────────┘  └────────────────┘  │   │
                          │   │                                             │   │
                          │   │  NAT Gateway: awg-nat-gateway              │   │
                          │   │  Public IP: awg-nat-pip (Static)           │   │
                          │   │  (Associated with app-subnet)              │   │
                          │   │                                             │   │
                          │   └─────────────────────────────────────────────┘  │
                          │                                                      │
                          └──────────────────────────────────────────────────────┘
```

### Resources Created

| Resource | Name | Purpose |
|---|---|---|
| Resource Group | `awg-rg` | Container for all resources |
| Virtual Network | `awg-vnet` | Private network (192.10.0.0/16) |
| Subnet | `appgw-subnet` | Dedicated to Application Gateway |
| Subnet | `app-subnet` | Backend VMs live here |
| Public IP | `awg-appgw-pip` | Frontend IP for App Gateway |
| Public IP | `awg-nat-pip` | Outbound IP for NAT Gateway |
| Application Gateway | `awg-appgw` | WAF_v2 — routes inbound HTTP |
| NAT Gateway | `awg-nat-gateway` | Outbound internet for VMs |
| Linux VM | `app1-vm` | Backend for app1 |
| Linux VM | `app2-vm` | Backend for app2 |
| NSG | `awg-vm-nsg` | Firewall for VM NICs |

---

## 🔄 Traffic Flow Explained

### Inbound Traffic (Internet → VM)

```
User's Browser
    │
    │  DNS lookup: app1.aasikdevops.website → App Gateway Public IP
    ▼
App Gateway Public IP  (awg-appgw-pip)
    │
    │  App Gateway receives HTTP request on port 80
    │  Reads the HTTP "Host" header → "app1.aasikdevops.website"
    │  Matches Listener 1 (multi-site listener for app1 domain)
    │  Applies Routing Rule 1 → sends to Backend Pool 1
    ▼
app1-vm  (192.10.1.x, private IP)  ←  Port 80
    │
    │  VM processes request, sends response back to App Gateway
    ▼
App Gateway  →  returns response to user's browser
```

### Outbound Traffic (VM → Internet)

```
app1-vm or app2-vm  (private IP, app-subnet)
    │
    │  VM sends packet to internet (e.g., apt update, API call)
    │  Packet source = VM private IP (e.g., 192.10.1.4)
    ▼
NAT Gateway  (awg-nat-gateway, associated with app-subnet)
    │
    │  NAT Gateway translates source IP:
    │  192.10.1.4  →  awg-nat-pip (Static Public IP)
    ▼
Internet  ← packet arrives from NAT Gateway's public IP

Response returns to NAT Gateway → translated back → delivered to VM
```

---

## 📁 Project Structure

```
awg_terraform/
│
├── main.tf              ← Root orchestrator (calls all modules)
├── variables.tf         ← All variable declarations
├── outputs.tf           ← Exposes important values post-deploy
├── provider.tf          ← Azure provider + version lock
├── terraform.tfvars     ← Actual variable values (edit this!)
│
└── modules/
    │
    ├── resource_group/
    │   ├── main.tf      ← Creates Azure Resource Group
    │   ├── variables.tf ← Module input variables
    │   └── outputs.tf   ← Exposes RG name, location, ID
    │
    ├── network/
    │   ├── main.tf      ← Creates VNet + 2 subnets
    │   ├── variables.tf ← Module input variables
    │   └── outputs.tf   ← Exposes subnet IDs (consumed by other modules)
    │
    ├── nat_gateway/
    │   ├── main.tf      ← Creates NAT GW + Public IP + subnet association
    │   ├── variables.tf ← Module input variables
    │   └── outputs.tf   ← Exposes NAT public IP address
    │
    ├── app_gateway/
    │   ├── main.tf      ← Creates App GW + Public IP + listeners + rules
    │   ├── variables.tf ← Module input variables
    │   └── outputs.tf   ← Exposes App GW public IP address
    │
    └── linux_vm/
        ├── main.tf      ← Creates NSG + 2 NICs + NIC-NSG assoc + 2 VMs
        ├── variables.tf ← Module input variables
        └── outputs.tf   ← Exposes VM private IPs (consumed by app_gateway)
```

---

## 📦 Module Reference

### `module.resource_group`
| Input | Description |
|---|---|
| `resource_group_name` | Name of the RG to create |
| `location` | Azure region |
| `environment` / `project_name` | Tags |

| Output | Description |
|---|---|
| `resource_group_name` | Name (consumed by all other modules) |
| `resource_group_location` | Region (consumed by all other modules) |

---

### `module.network`
| Input | Description |
|---|---|
| `vnet_name` | Name of the VNet |
| `vnet_address_space` | CIDR (e.g., `["192.10.0.0/16"]`) |
| `appgw_subnet_name` / `appgw_subnet_prefix` | App GW subnet |
| `app_subnet_name` / `app_subnet_prefix` | VM subnet |

| Output | Description |
|---|---|
| `appgw_subnet_id` | Passed to `app_gateway` module |
| `app_subnet_id` | Passed to `nat_gateway` and `linux_vm` modules |

---

### `module.nat_gateway`
| Input | Description |
|---|---|
| `nat_gateway_name` | Name of NAT GW |
| `nat_public_ip_name` | Name of Public IP |
| `app_subnet_id` | Subnet to associate with |

| Output | Description |
|---|---|
| `nat_public_ip_address` | The outbound public IP |

---

### `module.app_gateway`
| Input | Description |
|---|---|
| `appgw_name` | Name of App Gateway |
| `appgw_subnet_id` | Dedicated App GW subnet |
| `app1_domain` / `app2_domain` | Multi-site listener hostnames |
| `vm1_private_ip` / `vm2_private_ip` | Backend pool IPs |

| Output | Description |
|---|---|
| `appgw_public_ip_address` | Frontend public IP (set DNS A records here) |

---

### `module.linux_vm`
| Input | Description |
|---|---|
| `vm1_name` / `vm2_name` | VM names |
| `vm_size` | Azure VM SKU |
| `app_subnet_id` | Subnet for both VMs |
| `admin_username` / `admin_password` | OS credentials |

| Output | Description |
|---|---|
| `vm1_private_ip` | Passed to `app_gateway` backend pool 1 |
| `vm2_private_ip` | Passed to `app_gateway` backend pool 2 |

---

## ✅ Prerequisites

Before deploying, ensure you have:

1. **Azure CLI** installed — [Download](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
2. **Terraform CLI** installed — [Download](https://developer.hashicorp.com/terraform/downloads)
3. An **Azure Subscription** with sufficient permissions
4. Resource Providers already registered (since `resource_provider_registrations = "none"`):
   - `Microsoft.Network`
   - `Microsoft.Compute`

### Register resource providers (run once):
```bash
az provider register --namespace Microsoft.Network
az provider register --namespace Microsoft.Compute
```

---

## 🚀 Step-by-Step Deployment

### Step 1 — Authenticate to Azure

```bash
az login
```

This opens a browser window. Sign in with your Azure account.

To confirm your active subscription:
```bash
az account show
```

To switch subscription (if you have multiple):
```bash
az account set --subscription "<Your-Subscription-ID>"
```

---

### Step 2 — Edit Variables (Optional)

Open `terraform.tfvars` and update any values:

```hcl
# Change the password BEFORE deploying!
admin_password = "YourSecureP@ssword123!"
```

> ⚠️ **Never commit `terraform.tfvars` to Git if it contains passwords!**
> Add it to `.gitignore`.

---

### Step 3 — `terraform init`

```bash
cd c:\Users\Admin\Desktop\awg_terraform
terraform init
```

**What this does:**
- Downloads the `azurerm` provider plugin (version 4.71.0)
- Initialises the local `.terraform` directory
- Prepares the backend (local state by default)

You should see:
```
Terraform has been successfully initialized!
```

---

### Step 4 — `terraform validate`

```bash
terraform validate
```

**What this does:**
- Checks that all `.tf` files have valid HCL syntax
- Verifies required arguments are present
- Does NOT contact Azure — purely local check

You should see:
```
Success! The configuration is valid.
```

---

### Step 5 — `terraform plan`

```bash
terraform plan -out=tfplan
```

**What this does:**
- Contacts Azure to compare desired state (your code) vs current state (Azure)
- Shows a detailed list of resources to be CREATED / CHANGED / DESTROYED
- Saves the plan to `tfplan` file (used in apply step)

Review the output carefully. You should see `Plan: 20+ to add, 0 to change, 0 to destroy.`

---

### Step 6 — `terraform apply`

```bash
terraform apply tfplan
```

**What this does:**
- Executes the saved plan
- Creates all resources in Azure in the correct dependency order
- Takes approximately **5–10 minutes** to complete (Application Gateway is slow to provision)

After completion you will see all outputs:
```
Outputs:

appgw_public_ip_address  = "20.x.x.x"
nat_public_ip_address    = "20.y.y.y"
vm1_private_ip           = "192.10.1.4"
vm2_private_ip           = "192.10.1.5"
...
```

---

### Step 7 — Verify (Optional)

```bash
# List all resources in the resource group
az resource list --resource-group awg-rg --output table

# Show outputs at any time
terraform output
```

---

## 🌐 How Application Gateway Routing Works

### The Multi-Site Listener Concept

Think of the Application Gateway as a **smart traffic director** at the front door of your infrastructure:

```
                     ┌──────────────────────────────────────────┐
                     │          Application Gateway             │
                     │                                          │
Internet ───────────►│  Port 80 (Frontend)                     │
                     │                                          │
                     │  ┌──────────────────────────────────┐   │
                     │  │  Multi-Site Listeners             │   │
                     │  │                                   │   │
                     │  │  Listener 1:                      │   │
                     │  │  Host = app1.aasikdevops.website  │───┼──► Backend Pool 1 ──► VM1
                     │  │                                   │   │
                     │  │  Listener 2:                      │   │
                     │  │  Host = app2.aasikdevops.website  │───┼──► Backend Pool 2 ──► VM2
                     │  │                                   │   │
                     │  └──────────────────────────────────┘   │
                     └──────────────────────────────────────────┘
```

### How Domain-Based Routing Happens

1. A user visits `http://app1.aasikdevops.website`
2. Browser sends HTTP request with header: `Host: app1.aasikdevops.website`
3. App Gateway reads the `Host` header
4. Compares it against all listener `host_name` values
5. **Listener 1** matches → applies **Routing Rule 1** → forwards to **Backend Pool 1** (VM1)

If the user visits `http://app2.aasikdevops.website`:
- **Listener 2** matches → **Routing Rule 2** → **Backend Pool 2** (VM2)

> 💡 This is how ONE public IP can serve MULTIPLE websites — the domain name in the request determines which backend receives it.

---

## 🔒 How NAT Gateway Outbound Works

### The Problem Without NAT Gateway

VMs in `app-subnet` have **no public IP**. Without NAT Gateway, they cannot reach the internet at all — meaning `apt update`, `curl`, or any outbound request would fail.

### How NAT Gateway Solves This

```
VM1 (192.10.1.4)
    │
    │  Wants to run: apt update (needs internet)
    │  Sends packet: SRC=192.10.1.4  DST=91.189.91.81 (Ubuntu mirrors)
    ▼
app-subnet boundary
    │
    │  NAT Gateway is associated with this subnet
    │  Intercepts all outbound internet-bound traffic
    ▼
NAT Gateway (awg-nat-gateway)
    │
    │  Source NAT (SNAT): replaces 192.10.1.4 → awg-nat-pip public IP
    │  Tracks the connection in its SNAT table
    ▼
Internet  ← sees request from awg-nat-pip public IP

Response arrives at awg-nat-pip
    │
    │  NAT Gateway looks up its SNAT table
    │  Translates DST: awg-nat-pip → 192.10.1.4 (back to VM1)
    ▼
VM1 receives the response ✅
```

### Key Points
- Both VM1 and VM2 share the **same NAT Gateway public IP** for outbound
- Inbound connections from internet through the NAT IP are **not possible** (NAT GW is outbound-only)
- All inbound traffic must go through the **Application Gateway**

---

## 🔧 Variables Reference

| Variable | Default | Description |
|---|---|---|
| `location` | `Central India` | Azure region |
| `resource_group_name` | `awg-rg` | RG name |
| `vnet_name` | `awg-vnet` | VNet name |
| `vnet_address_space` | `192.10.0.0/16` | VNet CIDR |
| `appgw_subnet_name` | `appgw-subnet` | App GW subnet name |
| `appgw_subnet_prefix` | `192.10.0.0/24` | App GW subnet CIDR |
| `app_subnet_name` | `app-subnet` | VM subnet name |
| `app_subnet_prefix` | `192.10.1.0/24` | VM subnet CIDR |
| `nat_gateway_name` | `awg-nat-gateway` | NAT GW name |
| `nat_public_ip_name` | `awg-nat-pip` | NAT GW public IP name |
| `appgw_name` | `awg-appgw` | App GW name |
| `appgw_public_ip_name` | `awg-appgw-pip` | App GW public IP name |
| `appgw_sku_name` | `WAF_v2` | App GW SKU |
| `appgw_capacity` | `1` | App GW scale units |
| `app1_domain` | `app1.aasikdevops.website` | Listener 1 hostname |
| `app2_domain` | `app2.aasikdevops.website` | Listener 2 hostname |
| `vm_size` | `Standard_D2s_v3` | VM size |
| `admin_username` | `azureuser` | VM admin user |
| `admin_password` | `P@ssword1234!` | VM admin password (**CHANGE THIS!**) |
| `vm1_name` | `app1-vm` | First VM name |
| `vm2_name` | `app2-vm` | Second VM name |
| `nsg_name` | `awg-vm-nsg` | NSG name |

---

## 📤 Outputs Reference

After `terraform apply`, these values are printed:

| Output | Description |
|---|---|
| `resource_group_name` | Name of the resource group |
| `resource_group_location` | Region |
| `vnet_name` | VNet name |
| `vnet_id` | VNet resource ID |
| `appgw_subnet_id` | App GW subnet resource ID |
| `app_subnet_id` | VM subnet resource ID |
| `nat_gateway_name` | NAT GW name |
| `nat_public_ip_address` | NAT GW outbound public IP |
| `appgw_name` | App GW name |
| `appgw_public_ip_address` | ⭐ App GW frontend IP (set DNS here!) |
| `vm1_private_ip` | VM1 private IP |
| `vm2_private_ip` | VM2 private IP |
| `vm1_name` | VM1 name |
| `vm2_name` | VM2 name |

---

## 🌍 DNS Configuration

After deployment, configure DNS A records at your domain registrar:

```
app1.aasikdevops.website  →  A  →  <appgw_public_ip_address>
app2.aasikdevops.website  →  A  →  <appgw_public_ip_address>
```

Both domains point to the **same** App Gateway public IP. The App Gateway uses the `Host` header to route to the correct backend.

---

## 🗑 Clean Up

To destroy ALL resources created by this project:

```bash
terraform destroy
```

Terraform will show a plan of everything to be deleted. Type `yes` to confirm.

> ⚠️ This permanently deletes ALL resources in the deployment. There is no undo.

---

## 🔐 Production Hardening Tips

| Area | Current (Dev) | Recommended (Prod) |
|---|---|---|
| VM Auth | Password | SSH Public Key |
| NSG SSH Source | `*` (any IP) | Your office/VPN IP only |
| WAF Mode | `Detection` | `Prevention` |
| App GW capacity | `1` | `2+` for redundancy |
| State backend | Local file | Azure Blob Storage |
| Secrets | `tfvars` | Azure Key Vault |
| HTTPS | Not configured | Add TLS cert + port 443 listener |

### Enable remote state (recommended for teams):

```hcl
# Add to provider.tf
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "tfstate12345"
    container_name       = "tfstate"
    key                  = "awg.terraform.tfstate"
  }
}
```

---

## 👤 Author

**Project:** AWG Azure Terraform  
**Region:** Central India  
**Terraform Provider:** azurerm `4.71.0`  
**Managed by:** Terraform
