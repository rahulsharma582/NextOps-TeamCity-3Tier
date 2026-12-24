module "rg" {
  source   = "../../modules/resource-group"
  name     = "${var.project}-dev-rg"
  location = var.location
  tags     = var.tags
}

module "network" {
  source              = "../../modules/network"
  name                = "${var.project}-dev-vnet"
  location            = var.location
  resource_group_name = module.rg.name
  address_space       = var.address_space
  subnets             = var.subnets
  tags                = var.tags
}

module "monitoring" {
  source              = "../../modules/monitoring"
  name                = "${var.project}-dev-law"
  location            = var.location
  resource_group_name = module.rg.name
  tags                = var.tags
}
