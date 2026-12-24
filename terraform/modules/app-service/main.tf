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
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_service_plan" "this" {
  name                = "${var.name}-plan"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.sku_name
  tags                = var.tags
}

resource "azurerm_linux_web_app" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.this.id
  https_only          = true

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on = true
    application_stack {
      docker_image_name   = var.docker_image
      docker_registry_url = "https://${var.acr_login_server}"
    }
  }

  app_settings = {
    WEBSITES_PORT              = tostring(var.container_port)
    DOCKER_REGISTRY_SERVER_URL = "https://${var.acr_login_server}"
  }
  tags = var.tags
}
output "default_hostname" {
  value = azurerm_linux_web_app.this.default_hostname
}
output "principal_id" {
  value = azurerm_linux_web_app.this.identity[0].principal_id
}
