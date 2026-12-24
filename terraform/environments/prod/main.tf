module "rg" {
  source   = "../../modules/resource-group"
  name     = "${var.project}-prod-rg"
  location = var.location
  tags     = var.tags
}

module "network" {
  source              = "../../modules/network"
  name                = "${var.project}-prod-vnet"
  location            = var.location
  resource_group_name = module.rg.name
  address_space       = var.address_space
  subnets             = var.subnets
  tags                = var.tags
}

module "monitoring" {
  source              = "../../modules/monitoring"
  name                = "${var.project}-prod-law"
  location            = var.location
  resource_group_name = module.rg.name
  tags                = var.tags
}
