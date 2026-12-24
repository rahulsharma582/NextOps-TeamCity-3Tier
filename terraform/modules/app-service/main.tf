variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "sku_name" {
  type    = string
  default = "B1"
}
variable "create_service_plan" {
  type    = bool
  default = true
}
variable "existing_service_plan_id" {
  type     = string
  default  = null
  nullable = true
}
variable "docker_image" {
  type = string
}
variable "container_port" {
  type    = number
  default = 8000
}
variable "acr_login_server" {
  type = string
}
variable "acr_id" {
  type = string
}
variable "integration_subnet_id" {
  type = string
}
variable "enable_private_endpoint" {
  type    = bool
  default = false
}
variable "private_endpoint_subnet_id" {
  type = string
}
variable "private_dns_zone_id" {
  type = string
}
variable "app_settings" {
  type      = map(string)
  default   = {}
  sensitive = true
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_service_plan" "this" {
  count               = var.create_service_plan ? 1 : 0
  name                = "${var.name}-plan"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.sku_name
  tags                = var.tags
}

resource "azurerm_linux_web_app" "this" {
  name                      = var.name
  resource_group_name       = var.resource_group_name
  location                  = var.location
  service_plan_id           = var.create_service_plan ? azurerm_service_plan.this[0].id : var.existing_service_plan_id
  https_only                = true
  public_network_access_enabled = !var.enable_private_endpoint
  virtual_network_subnet_id = var.integration_subnet_id

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on                              = !contains(["F1", "D1", "FREE", "SHARED"], upper(var.sku_name))
    container_registry_use_managed_identity = true

    application_stack {
      docker_image_name   = var.docker_image
      docker_registry_url = "https://${var.acr_login_server}"
    }
  }

  app_settings = merge({
    WEBSITES_PORT                       = tostring(var.container_port)
    WEBSITES_ENABLE_APP_SERVICE_STORAGE = "false"
    DOCKER_REGISTRY_SERVER_URL          = "https://${var.acr_login_server}"
  }, var.app_settings)

  tags = var.tags
}

resource "azurerm_private_endpoint" "this" {
  count               = var.enable_private_endpoint ? 1 : 0
  name                = "${var.name}-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${var.name}-private-connection"
    private_connection_resource_id = azurerm_linux_web_app.this.id
    subresource_names              = ["sites"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }

  tags = var.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id                     = azurerm_linux_web_app.this.identity[0].principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

output "service_plan_id" {
  value = var.create_service_plan ? azurerm_service_plan.this[0].id : var.existing_service_plan_id
}

output "default_hostname" {
  value = azurerm_linux_web_app.this.default_hostname
}

output "principal_id" {
  value = azurerm_linux_web_app.this.identity[0].principal_id
}

output "id" {
  value = azurerm_linux_web_app.this.id
}
