variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "sku" {
  type    = string
  default = "Basic"
}
variable "admin_enabled" {
  type    = bool
  default = false
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_container_registry" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  admin_enabled       = var.admin_enabled
  role_assignment_mode = "LegacyRegistryPermissions"
  tags                = var.tags
}
output "id" {
  value = azurerm_container_registry.this.id
}
output "login_server" {
  value = azurerm_container_registry.this.login_server
}
