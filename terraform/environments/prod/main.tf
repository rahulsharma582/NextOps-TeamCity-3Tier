data "azurerm_client_config" "current" {}

resource "terraform_data" "configuration_guard" {
  input = var.deployment_target
  lifecycle {
    precondition {
      condition = var.deployment_target == "none" || (var.acr_name != null && var.acr_name != "" && var.teamcity_acr_pusher_object_id != null && var.teamcity_acr_pusher_object_id != "" && (var.deployment_target == "vm" || var.enable_data_services))
      error_message = "A compute target requires acr_name and teamcity_acr_pusher_object_id; App Service and AKS also require enable_data_services=true."
    }
    precondition {
      condition = !var.enable_data_services || (var.postgres_server_name != null && var.postgres_server_name != "" && nonsensitive(var.postgres_admin_password != null && var.postgres_admin_password != "") && var.key_vault_name != null && var.key_vault_name != "")
      error_message = "Data services require postgres_server_name, postgres_admin_password and key_vault_name."
    }
    precondition {
      condition = var.deployment_target != "vm" || (nonsensitive(var.vm_admin_ssh_public_key != null && var.vm_admin_ssh_public_key != "") && var.vm_acr_puller_object_id != null && var.vm_acr_puller_object_id != "" && var.octopus_worker_subnet_cidr != null && var.octopus_worker_subnet_cidr != "")
      error_message = "VM deployment requires vm_admin_ssh_public_key, vm_acr_puller_object_id and octopus_worker_subnet_cidr."
    }
    precondition {
      condition     = var.deployment_target != "vm" || !var.enable_data_services
      error_message = "VM mode uses PostgreSQL in its Docker Compose stack; disable enable_data_services to avoid creating an unused managed database and Key Vault."
    }
    precondition {
      condition = var.deployment_target != "aks" || (var.aks_deployer_object_id != null && var.aks_deployer_object_id != "")
      error_message = "AKS deployment requires aks_deployer_object_id for the Octopus service principal."
    }
    precondition {
      condition = var.deployment_target != "appservice" || (var.appservice_deployer_object_id != null && var.appservice_deployer_object_id != "")
      error_message = "App Service deployment requires appservice_deployer_object_id for the Octopus service principal."
    }
  }
}

locals {
  common_name     = "${var.project}-prod"
  app_service_prefix = coalesce(var.app_service_name_prefix, replace(local.common_name, "-", ""))
  create_compute  = var.deployment_target != "none"
  create_database = var.enable_data_services
}

module "rg" {
  source   = "../../modules/resource-group"
  name     = "${local.common_name}-rg"
  location = var.location
  tags     = var.tags
}

module "network" {
  source              = "../../modules/network"
  name                = "${local.common_name}-vnet"
  location            = var.location
  resource_group_name = module.rg.name
  address_space       = var.address_space
  subnets             = var.subnets
  tags                = var.tags
}

module "monitoring" {
  source              = "../../modules/monitoring"
  name                = "${local.common_name}-law"
  location            = var.location
  resource_group_name = module.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "postgres" {
  count               = local.create_database ? 1 : 0
  name                = "private.postgres.database.azure.com"
  resource_group_name = module.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgres" {
  count                 = local.create_database ? 1 : 0
  name                  = "${local.common_name}-postgres-dns-link"
  resource_group_name   = module.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.postgres[0].name
  virtual_network_id    = module.network.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

resource "azurerm_private_dns_zone" "key_vault" {
  count               = local.create_database ? 1 : 0
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = module.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "key_vault" {
  count                 = local.create_database ? 1 : 0
  name                  = "${local.common_name}-kv-dns-link"
  resource_group_name   = module.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.key_vault[0].name
  virtual_network_id    = module.network.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

module "acr" {
  count               = local.create_compute ? 1 : 0
  source              = "../../modules/acr"
  name                = var.acr_name
  resource_group_name = module.rg.name
  location            = var.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = var.tags
}

resource "azurerm_role_assignment" "teamcity_acr_push" {
  count                = local.create_compute ? 1 : 0
  scope                = try(module.acr[0].id, "")
  role_definition_name = "AcrPush"
  principal_id         = var.teamcity_acr_pusher_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

module "postgres" {
  count                  = local.create_database ? 1 : 0
  source                 = "../../modules/postgres-flexible"
  name                   = var.postgres_server_name
  resource_group_name    = module.rg.name
  location               = var.location
  administrator_login    = var.postgres_admin_login
  administrator_password = var.postgres_admin_password
  delegated_subnet_id    = module.network.subnet_ids["postgres"]
  private_dns_zone_id    = azurerm_private_dns_zone.postgres[0].id
  sku_name               = "B_Standard_B1ms"
  storage_mb             = 32768
  backup_retention_days  = 7
  tags                   = var.tags
  depends_on             = [azurerm_private_dns_zone_virtual_network_link.postgres]
}

module "key_vault" {
  count                      = local.create_database ? 1 : 0
  source                     = "../../modules/key-vault"
  name                       = var.key_vault_name
  resource_group_name        = module.rg.name
  location                   = var.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  private_endpoint_subnet_id = module.network.subnet_ids["private-endpoints"]
  private_dns_zone_id        = azurerm_private_dns_zone.key_vault[0].id
  tags                       = var.tags
  depends_on                 = [azurerm_private_dns_zone_virtual_network_link.key_vault]
}

resource "azurerm_public_ip" "vm_nat" {
  count               = var.deployment_target == "vm" ? 1 : 0
  name                = "${local.common_name}-nat-pip"
  location            = var.location
  resource_group_name = module.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_nat_gateway" "vm" {
  count               = var.deployment_target == "vm" ? 1 : 0
  name                = "${local.common_name}-nat"
  location            = var.location
  resource_group_name = module.rg.name
  sku_name            = "Standard"
  idle_timeout_in_minutes = 10
  tags                = var.tags
}

resource "azurerm_nat_gateway_public_ip_association" "vm" {
  count                = var.deployment_target == "vm" ? 1 : 0
  nat_gateway_id       = azurerm_nat_gateway.vm[0].id
  public_ip_address_id = azurerm_public_ip.vm_nat[0].id
}

resource "azurerm_subnet_nat_gateway_association" "vm" {
  count          = var.deployment_target == "vm" ? 1 : 0
  subnet_id      = module.network.subnet_ids["app"]
  nat_gateway_id = azurerm_nat_gateway.vm[0].id
}

module "linux_vm" {
  count                = var.deployment_target == "vm" ? 1 : 0
  source               = "../../modules/linux-vm"
  name                 = "${local.common_name}-app-vm"
  resource_group_name  = module.rg.name
  location             = var.location
  subnet_id            = module.network.subnet_ids["app"]
  octopus_worker_subnet_cidr = var.octopus_worker_subnet_cidr
  admin_username       = "azureuser"
  admin_ssh_public_key = var.vm_admin_ssh_public_key
  vm_size              = var.vm_size
  tags                 = var.tags
  depends_on           = [azurerm_subnet_nat_gateway_association.vm]
}

resource "azurerm_role_assignment" "vm_acr_pull" {
  count                = var.deployment_target == "vm" ? 1 : 0
  scope                = try(module.acr[0].id, null)
  role_definition_name = "AcrPull"
  principal_id         = var.vm_acr_puller_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_private_dns_zone" "appservice" {
  count               = var.deployment_target == "appservice" ? 1 : 0
  name                = "privatelink.azurewebsites.net"
  resource_group_name = module.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "appservice" {
  count                 = var.deployment_target == "appservice" ? 1 : 0
  name                  = "${local.common_name}-appservice-dns-link"
  resource_group_name   = module.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.appservice[0].name
  virtual_network_id    = module.network.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

module "backend_appservice" {
  count                 = var.deployment_target == "appservice" && var.enable_data_services ? 1 : 0
  source                = "../../modules/app-service"
  name                  = "${local.app_service_prefix}-backend"
  resource_group_name   = module.rg.name
  location              = var.location
  sku_name              = var.app_service_sku
  docker_image          = "nextops-backend:bootstrap"
  container_port        = 8000
  acr_login_server      = try(module.acr[0].login_server, "")
  acr_id                = try(module.acr[0].id, "")
  integration_subnet_id = module.network.subnet_ids["appservice"]
  enable_private_endpoint = true
  private_endpoint_subnet_id = module.network.subnet_ids["private-endpoints"]
  private_dns_zone_id = try(azurerm_private_dns_zone.appservice[0].id, "")
  app_settings = {
    DATABASE_URL = "postgresql+psycopg://${var.postgres_admin_login}:${urlencode(coalesce(var.postgres_admin_password, "NOT_SET"))}@${try(module.postgres[0].fqdn, "")}:5432/nextops?sslmode=require"
  }
  tags       = var.tags
  depends_on = [module.postgres, azurerm_private_dns_zone_virtual_network_link.appservice]
}

module "frontend_appservice" {
  count                 = var.deployment_target == "appservice" && var.enable_data_services ? 1 : 0
  source                = "../../modules/app-service"
  name                  = "${local.app_service_prefix}-frontend"
  resource_group_name   = module.rg.name
  location              = var.location
  sku_name              = var.app_service_sku
  create_service_plan = false
  existing_service_plan_id = try(module.backend_appservice[0].service_plan_id, null)
  docker_image          = "nextops-frontend:bootstrap"
  container_port        = 80
  acr_login_server      = try(module.acr[0].login_server, "")
  acr_id                = try(module.acr[0].id, "")
  integration_subnet_id = module.network.subnet_ids["appservice"]
  enable_private_endpoint = false
  private_endpoint_subnet_id = module.network.subnet_ids["private-endpoints"]
  private_dns_zone_id = try(azurerm_private_dns_zone.appservice[0].id, "")
  app_settings = {
    BACKEND_URL = "https://${try(module.backend_appservice[0].default_hostname, "")}"
  }
  tags       = var.tags
  depends_on = [module.backend_appservice]
}

resource "azurerm_role_assignment" "octopus_frontend_webapp" {
  count                = var.deployment_target == "appservice" && var.enable_data_services ? 1 : 0
  scope                = try(module.frontend_appservice[0].id, "")
  role_definition_name = "Website Contributor"
  principal_id         = var.appservice_deployer_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "octopus_backend_webapp" {
  count                = var.deployment_target == "appservice" && var.enable_data_services ? 1 : 0
  scope                = try(module.backend_appservice[0].id, "")
  role_definition_name = "Website Contributor"
  principal_id         = var.appservice_deployer_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

module "aks" {
  count                      = var.deployment_target == "aks" ? 1 : 0
  source                     = "../../modules/aks"
  name                       = "${local.common_name}-aks"
  resource_group_name        = module.rg.name
  location                   = var.location
  dns_prefix                 = "${var.project}-prod"
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  subnet_id                  = module.network.subnet_ids["app"]
  log_analytics_workspace_id = module.monitoring.workspace_id
  node_count                 = var.aks_node_count
  node_vm_size               = var.aks_node_vm_size
  tags                       = var.tags
}

resource "azurerm_role_assignment" "aks_deployer_cluster_user" {
  count                = var.deployment_target == "aks" ? 1 : 0
  scope                = try(module.aks[0].id, "")
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = var.aks_deployer_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "aks_deployer_rbac_admin" {
  count                = var.deployment_target == "aks" ? 1 : 0
  scope                = try(module.aks[0].id, "")
  role_definition_name = "Azure Kubernetes Service RBAC Admin"
  principal_id         = var.aks_deployer_object_id
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  count                = var.deployment_target == "aks" ? 1 : 0
  scope                = try(module.acr[0].id, "")
  role_definition_name = "AcrPull"
  principal_id         = try(module.aks[0].kubelet_identity_object_id, null)
  principal_type = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
