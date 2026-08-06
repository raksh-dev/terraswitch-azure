# ------------------------------------------------------------------------------
# Remote State — Azure Storage Account backend
# ------------------------------------------------------------------------------
# The backend storage account is created ONCE (outside of this configuration)
# by scripts/bootstrap-backend.sh. Terraform cannot store its state in a
# resource it is about to create, hence the bootstrap step.
#
# Workspaces + azurerm backend:
#   Terraform automatically prefixes the blob name per workspace, e.g.:
#     default -> azure-multienv.tfstate
#     dev     -> azure-multienv.tfstateenv:dev
#     prod    -> azure-multienv.tfstateenv:prod
#     test    -> azure-multienv.tfstateenv:test
#
# NOTE: Access keys / SAS tokens are NOT stored here. Authentication to the
# backend uses your Azure CLI login (or ARM_ACCESS_KEY env var in CI).
# ------------------------------------------------------------------------------

terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"            # created by bootstrap script
    storage_account_name = "sttfstate<UNIQUE>"     # replace with output of bootstrap script
    container_name       = "tfstate"
    key                  = "azure-multienv.tfstate"
    use_azuread_auth     = true                    # no access keys needed; uses Azure AD RBAC
  }
}
