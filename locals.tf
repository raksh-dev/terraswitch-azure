# ------------------------------------------------------------------------------
# Workspace-driven environment configuration
# ------------------------------------------------------------------------------
# The SAME code deploys dev / prod / test (or any future workspace) — the only
# thing that changes is `terraform workspace select <name>`.
#
# BONUS requirement: because unknown workspaces fall back to `default_config`,
# a brand-new environment (e.g. "test", "qa", "staging") can be created with
#   terraform workspace new test && terraform apply
# without touching a single line of code.
# ------------------------------------------------------------------------------

locals {
  environment = terraform.workspace

  env_config = {
    dev = {
      location                 = "eastus"
      vnet_address_space       = ["10.10.0.0/16"]
      subnets                  = { app = "10.10.1.0/24", data = "10.10.2.0/24" }
      storage_replication_type = "LRS"
      storage_account_tier     = "Standard"
      key_vault_sku            = "standard"
      purge_protection_enabled = false # easy teardown in dev
      soft_delete_retention    = 7
    }

    prod = {
      location                 = "eastus2"
      vnet_address_space       = ["10.20.0.0/16"]
      subnets                  = { app = "10.20.1.0/24", data = "10.20.2.0/24" }
      storage_replication_type = "GRS" # geo-redundant in prod
      storage_account_tier     = "Standard"
      key_vault_sku            = "premium"
      purge_protection_enabled = true
      soft_delete_retention    = 90
    }

    test = {
      location                 = "westus2"
      vnet_address_space       = ["10.30.0.0/16"]
      subnets                  = { app = "10.30.1.0/24", data = "10.30.2.0/24" }
      storage_replication_type = "LRS"
      storage_account_tier     = "Standard"
      key_vault_sku            = "standard"
      purge_protection_enabled = false
      soft_delete_retention    = 7
    }
  }

  # Sensible defaults so ANY new workspace works with zero code changes.
  default_config = {
    location                 = var.location
    vnet_address_space       = ["10.99.0.0/16"]
    subnets                  = { app = "10.99.1.0/24", data = "10.99.2.0/24" }
    storage_replication_type = "LRS"
    storage_account_tier     = "Standard"
    key_vault_sku            = "standard"
    purge_protection_enabled = false
    soft_delete_retention    = 7
  }

  config = lookup(local.env_config, local.environment, local.default_config)

  name_prefix = "${var.project}-${local.environment}"

  common_tags = merge(
    {
      project     = var.project
      environment = local.environment
      managed_by  = "terraform"
      workspace   = terraform.workspace
    },
    var.tags
  )
}
