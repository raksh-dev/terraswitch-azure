# ------------------------------------------------------------------------------
# Root composition — wires the four modules together.
# Environment differences come exclusively from locals.tf + terraform.workspace.
# ------------------------------------------------------------------------------

data "azurerm_client_config" "current" {}

# Random suffix per workspace for globally-unique names (storage / key vault).
# Stored in state, so it stays stable across plans within a workspace.
resource "random_string" "suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

# ---------------------------- Resource Group ---------------------------------

module "resource_group" {
  source = "./modules/resource_group"

  name     = "rg-${local.name_prefix}"
  location = local.config.location
  tags     = local.common_tags
}

# ---------------------------- Virtual Network ---------------------------------

module "virtual_network" {
  source = "./modules/virtual_network"

  name                = "vnet-${local.name_prefix}"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  address_space       = local.config.vnet_address_space
  subnets             = local.config.subnets
  tags                = local.common_tags
}

# ---------------------------- Storage Account ---------------------------------

module "storage_account" {
  source = "./modules/storage_account"

  # Storage account names: 3-24 chars, lowercase alphanumeric, globally unique
  name                     = lower(replace("st${var.project}${local.environment}${random_string.suffix.result}", "-", ""))
  resource_group_name      = module.resource_group.name
  location                 = module.resource_group.location
  account_tier             = local.config.storage_account_tier
  account_replication_type = local.config.storage_replication_type
  allowed_ip_ranges        = var.allowed_ip_ranges
  allowed_subnet_ids       = [module.virtual_network.subnet_ids["app"]]
  tags                     = local.common_tags
}

# ------------------------------ Key Vault -------------------------------------

module "key_vault" {
  source = "./modules/key_vault"

  # Key vault names: 3-24 chars, globally unique
  name                       = "kv-${var.project}-${local.environment}-${random_string.suffix.result}"
  resource_group_name        = module.resource_group.name
  location                   = module.resource_group.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = local.config.key_vault_sku
  purge_protection_enabled   = local.config.purge_protection_enabled
  soft_delete_retention_days = local.config.soft_delete_retention
  admin_object_id            = var.kv_admin_object_id != "" ? var.kv_admin_object_id : data.azurerm_client_config.current.object_id
  allowed_ip_ranges          = var.allowed_ip_ranges
  allowed_subnet_ids         = [module.virtual_network.subnet_ids["app"]]
  tags                       = local.common_tags
}
