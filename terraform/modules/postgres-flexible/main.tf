variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "administrator_login" {
  type = string
}
variable "administrator_password" {
  type      = string
  sensitive = true
}
variable "delegated_subnet_id" {
  type = string
}
variable "private_dns_zone_id" {
  type = string
}
variable "sku_name" {
  type    = string
  default = "B_Standard_B1ms"
}
variable "storage_mb" {
  type    = number
  default = 32768
}
variable "postgres_version" {
  type    = string
  default = "16"
}
variable "backup_retention_days" {
  type    = number
  default = 7
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_postgresql_flexible_server" "this" {
  name                   = var.name
  resource_group_name    = var.resource_group_name
  location               = var.location
  version                = var.postgres_version
  administrator_login    = var.administrator_login
  administrator_password = var.administrator_password
  sku_name               = var.sku_name
  storage_mb             = var.storage_mb
  backup_retention_days  = var.backup_retention_days
  delegated_subnet_id    = var.delegated_subnet_id
  private_dns_zone_id    = var.private_dns_zone_id
  public_network_access_enabled = false

  depends_on = [var.private_dns_zone_id]
  tags = var.tags
}

resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "nextops"
  server_id = azurerm_postgresql_flexible_server.this.id
  collation = "en_US.utf8"
  charset   = "UTF8"
}

output "server_id" {
  value = azurerm_postgresql_flexible_server.this.id
}
output "fqdn" {
  value = azurerm_postgresql_flexible_server.this.fqdn
}
output "database_name" {
  value = azurerm_postgresql_flexible_server_database.app.name
}
