terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }

  # Authentication is intentionally NOT hardcoded.
  # Use one of the following (in order of preference):
  #   1. Azure CLI:            az login
  #   2. Environment variables: ARM_CLIENT_ID, ARM_CLIENT_SECRET,
  #                             ARM_SUBSCRIPTION_ID, ARM_TENANT_ID
  #   3. Managed Identity / OIDC in CI pipelines
}
