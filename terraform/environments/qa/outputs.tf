output "resource_group_name" { value = module.rg.name }
output "vnet_id" { value = module.network.vnet_id }
output "subnet_ids" { value = module.network.subnet_ids }
output "log_analytics_workspace_id" { value = module.monitoring.workspace_id }
output "acr_login_server" { value = try(module.acr[0].login_server, null) }
output "postgres_fqdn" { value = try(module.postgres[0].fqdn, null) }
output "key_vault_uri" { value = try(module.key_vault[0].uri, null) }
output "vm_private_ip" { value = try(module.linux_vm[0].private_ip, null) }
output "frontend_appservice_hostname" { value = try(module.frontend_appservice[0].default_hostname, null) }
output "backend_appservice_hostname" { value = try(module.backend_appservice[0].default_hostname, null) }
output "aks_name" { value = try(module.aks[0].name, null) }

output "vm_nat_public_ip" {
  value = try(azurerm_public_ip.vm_nat[0].ip_address, null)
}
