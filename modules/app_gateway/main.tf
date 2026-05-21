# =============================================================================
# modules/app_gateway/main.tf
# =============================================================================
# PURPOSE:
#   Creates an Azure Application Gateway (WAF_v2) with:
#     - One Static Standard Public IP (frontend)
#     - One standalone WAF Policy (replaces deprecated waf_configuration block)
#     - Two multi-site HTTP listeners (one per domain)
#     - Two backend pools (one per VM)
#     - Two backend HTTP settings
#     - Two routing rules mapping each listener → backend pool
#
# IMPORTANT FIX — WAF Policy change:
#   Azure retired the inline "waf_configuration" block inside azurerm_application_gateway.
#   Error: ApplicationGatewayWafConfigurationDeprecated
#   Fix : Create a separate azurerm_web_application_firewall_policy resource and
#         attach it to the Application Gateway using firewall_policy_id.
#
# TRAFFIC FLOW (Inbound):
#   Internet
#     → DNS resolves python.aasikdevops.website → App Gateway Public IP
#     → App Gateway receives request on port 80
#     → Listener matches Host header ("python.aasikdevops.website")
#     → Routing Rule maps listener → Backend Pool 1
#     → Backend Pool 1 forwards to VM1 private IP on port 80
#     → VM1 responds back through App Gateway to the user
#
# MULTI-SITE LISTENERS:
#   Normal (basic) listeners catch ALL traffic on a port.
#   Multi-site listeners match a specific hostname (Host header).
#   This allows ONE Application Gateway to serve MULTIPLE websites
#   using a single public IP address — very cost-effective!
# =============================================================================

# -------------------------------------------------------
# Public IP for Application Gateway
# -------------------------------------------------------
# The App Gateway needs its own public IP — this is what your DNS
# records (A records) should point to.
# Must be Static + Standard SKU for WAF_v2.
# -------------------------------------------------------

resource "azurerm_public_ip" "appgw_pip" {
  name                = var.appgw_public_ip_name        # e.g., "awg-appgw-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"   # Static = IP never changes
  sku                 = "Standard" # Standard SKU required for WAF_v2

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
    purpose     = "appgw-frontend"
  }
}

# -------------------------------------------------------
# Local values — naming helpers
# -------------------------------------------------------
# Locals allow you to define reusable name strings inside a module.
# Application Gateway requires every sub-component to have a unique name.
# Using locals keeps the code DRY (Don't Repeat Yourself).
# -------------------------------------------------------

locals {
  # Frontend IP configuration name — links App GW to its public IP
  frontend_ip_config_name = "appgw-frontend-ip"

  # Frontend port name — defines which port App GW listens on
  frontend_port_name = "appgw-frontend-port-80"

  # Backend address pool names — one pool per VM / application
  backend_pool_1_name = "backend-pool-app1"
  backend_pool_2_name = "backend-pool-app2"

  # Backend HTTP settings names — defines how App GW talks to backends
  http_setting_1_name = "http-settings-app1"
  http_setting_2_name = "http-settings-app2"

  # Listener names — one listener per domain (multi-site)
  listener_1_name = "listener-app1"
  listener_2_name = "listener-app2"

  # Routing rule names — maps each listener to a backend pool
  rule_1_name = "rule-app1"
  rule_2_name = "rule-app2"

  # Gateway IP configuration name — links App GW to its subnet
  gateway_ip_config_name = "appgw-gateway-ip-config"
}

# -------------------------------------------------------
# WAF Policy  (replaces the deprecated waf_configuration block)
# -------------------------------------------------------
# Azure retired the inline waf_configuration block inside the gateway.
# The modern approach is to create a SEPARATE WAF policy resource and
# attach it to the gateway via firewall_policy_id.
#
# This resource defines:
#   - managed_rules  → OWASP 3.2 ruleset (industry standard)
#   - policy_settings → Detection mode (logs threats, doesn't block)
#     Change firewall_mode to "Prevention" in production to block attacks.
# -------------------------------------------------------

resource "azurerm_web_application_firewall_policy" "waf_policy" {
  name                = "${var.appgw_name}-waf-policy"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Policy settings control overall WAF behaviour
  policy_settings {
    enabled                     = true
    mode                        = "Detection"   # Use "Prevention" in production
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 100
  }

  # Managed rules — OWASP Core Rule Set 3.2
  # These are maintained by Microsoft and cover the OWASP Top 10 vulnerabilities
  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# -------------------------------------------------------
# Application Gateway (WAF_v2)
# -------------------------------------------------------
# This is the main resource. It contains ALL sub-components
# defined as nested blocks (not separate resources).
#
# WAF_v2 = Web Application Firewall version 2
#   - Protects against OWASP Top 10 attacks (SQL injection, XSS, etc.)
#   - Auto-scaling capable
#   - Zone redundant
#
# firewall_policy_id links this gateway to the WAF policy above.
# -------------------------------------------------------

resource "azurerm_application_gateway" "this" {
  name                = var.appgw_name                  # e.g., "awg-appgw"
  location            = var.location
  resource_group_name = var.resource_group_name

  # ----------------------------------------------------------
  # SKU: Defines the tier and size of the Application Gateway
  # ----------------------------------------------------------
  # name     = "WAF_v2"  → enables Web Application Firewall
  # tier     = "WAF_v2"  → matches the name for WAF_v2
  # capacity = 1         → number of scale units (1 = minimum)
  # ----------------------------------------------------------
  sku {
    name     = var.appgw_sku_name     # "WAF_v2"
    tier     = var.appgw_sku_tier     # "WAF_v2"
    capacity = var.appgw_capacity     # 1
  }

  # ----------------------------------------------------------
  # Attach the WAF Policy
  # ----------------------------------------------------------
  # This replaces the old (now retired) waf_configuration block.
  # We reference the azurerm_web_application_firewall_policy created above.
  # ----------------------------------------------------------
  firewall_policy_id = azurerm_web_application_firewall_policy.waf_policy.id

  # ----------------------------------------------------------
  # Gateway IP Configuration
  # ----------------------------------------------------------
  # This connects the Application Gateway to the appgw-subnet.
  # The App Gateway deploys its internal nodes inside this subnet.
  # ----------------------------------------------------------
  gateway_ip_configuration {
    name      = local.gateway_ip_config_name
    subnet_id = var.appgw_subnet_id               # appgw-subnet ID
  }

  # ----------------------------------------------------------
  # Frontend Port
  # ----------------------------------------------------------
  # Defines the port the App Gateway listens on for incoming traffic.
  # We use port 80 (HTTP). For HTTPS, you would add port 443 here.
  # ----------------------------------------------------------
  frontend_port {
    name = local.frontend_port_name
    port = 80
  }

  # ----------------------------------------------------------
  # Frontend IP Configuration
  # ----------------------------------------------------------
  # Links the App Gateway to its public IP address.
  # This is the IP that DNS records and clients connect to.
  # ----------------------------------------------------------
  frontend_ip_configuration {
    name                 = local.frontend_ip_config_name
    public_ip_address_id = azurerm_public_ip.appgw_pip.id
  }

  # ----------------------------------------------------------
  # Backend Address Pool 1 — for app1.aasikdevops.website → VM1
  # ----------------------------------------------------------
  # A backend pool holds the IP addresses of the servers that
  # will handle requests. Here we add VM1's private IP.
  # ----------------------------------------------------------
  backend_address_pool {
    name         = local.backend_pool_1_name      # "backend-pool-app1"
    ip_addresses = [var.vm1_private_ip]           # VM1 private IP (from linux_vm module)
  }

  # ----------------------------------------------------------
  # Backend Address Pool 2 — for app2.aasikdevops.website → VM2
  # ----------------------------------------------------------
  backend_address_pool {
    name         = local.backend_pool_2_name      # "backend-pool-app2"
    ip_addresses = [var.vm2_private_ip]           # VM2 private IP (from linux_vm module)
  }

  # ----------------------------------------------------------
  # Backend HTTP Settings 1 — for app1 backend
  # ----------------------------------------------------------
  # These settings control how App Gateway communicates with the backend VM.
  # protocol              = "Http"  → plain HTTP to the backend (port 80)
  # request_timeout       = 60      → max seconds to wait for VM response
  # cookie_based_affinity = "Disabled" → no sticky sessions (stateless apps)
  # ----------------------------------------------------------
  backend_http_settings {
    name                  = local.http_setting_1_name   # "http-settings-app1"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }

  # ----------------------------------------------------------
  # Backend HTTP Settings 2 — for app2 backend
  # ----------------------------------------------------------
  backend_http_settings {
    name                  = local.http_setting_2_name   # "http-settings-app2"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }

  # ----------------------------------------------------------
  # HTTP Listener 1 — Multi-site listener for app1.aasikdevops.website
  # ----------------------------------------------------------
  # listener_type = "MultiSite" means this listener ONLY matches requests
  # where the HTTP Host header equals the specified host_name.
  # This allows one App Gateway to handle multiple domains.
  # ----------------------------------------------------------
  http_listener {
    name                           = local.listener_1_name        # "listener-app1"
    frontend_ip_configuration_name = local.frontend_ip_config_name
    frontend_port_name             = local.frontend_port_name
    protocol                       = "Http"
    host_name                      = var.app1_domain              # "app1.aasikdevops.website"
    # listener_type is implicitly "MultiSite" when host_name is set
  }

  # ----------------------------------------------------------
  # HTTP Listener 2 — Multi-site listener for app2.aasikdevops.website
  # ----------------------------------------------------------
  http_listener {
    name                           = local.listener_2_name        # "listener-app2"
    frontend_ip_configuration_name = local.frontend_ip_config_name
    frontend_port_name             = local.frontend_port_name
    protocol                       = "Http"
    host_name                      = var.app2_domain              # "app2.aasikdevops.website"
  }

  # ----------------------------------------------------------
  # Request Routing Rule 1 — Listener 1 → Backend Pool 1
  # ----------------------------------------------------------
  # A routing rule is the glue that connects:
  #   HTTP Listener  →  Backend HTTP Settings  →  Backend Pool
  #
  # rule_type = "Basic" → straightforward 1:1 routing
  #   (Use "PathBasedRouting" if you need URL path-based routing)
  # priority  = 100  → lower number = higher priority (evaluated first)
  # ----------------------------------------------------------
  request_routing_rule {
    name                       = local.rule_1_name            # "rule-app1"
    rule_type                  = "Basic"
    http_listener_name         = local.listener_1_name        # matches listener for app1
    backend_address_pool_name  = local.backend_pool_1_name    # sends to VM1
    backend_http_settings_name = local.http_setting_1_name
    priority                   = 100
  }

  # ----------------------------------------------------------
  # Request Routing Rule 2 — Listener 2 → Backend Pool 2
  # ----------------------------------------------------------
  request_routing_rule {
    name                       = local.rule_2_name            # "rule-app2"
    rule_type                  = "Basic"
    http_listener_name         = local.listener_2_name        # matches listener for app2
    backend_address_pool_name  = local.backend_pool_2_name    # sends to VM2
    backend_http_settings_name = local.http_setting_2_name
    priority                   = 200
  }

  tags = {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  }
}
