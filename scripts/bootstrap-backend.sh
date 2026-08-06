#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# One-time bootstrap for the Terraform remote-state backend.
# Creates: resource group + storage account + blob container for state files.
# Run:  ./scripts/bootstrap-backend.sh
# ------------------------------------------------------------------------------
set -euo pipefail

LOCATION="${LOCATION:-eastus}"
RG_NAME="${RG_NAME:-rg-tfstate}"
CONTAINER_NAME="${CONTAINER_NAME:-tfstate}"
# Random suffix keeps the storage account name globally unique
SA_NAME="${SA_NAME:-sttfstate$RANDOM$RANDOM}"

echo ">> Creating resource group: $RG_NAME"
az group create --name "$RG_NAME" --location "$LOCATION" --output none

echo ">> Creating storage account: $SA_NAME"
az storage account create \
  --name "$SA_NAME" \
  --resource-group "$RG_NAME" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --https-only true \
  --allow-blob-public-access false \
  --output none

echo ">> Creating blob container: $CONTAINER_NAME (Azure AD auth)"
az storage container create \
  --name "$CONTAINER_NAME" \
  --account-name "$SA_NAME" \
  --auth-mode login \
  --output none

echo ">> Granting yourself 'Storage Blob Data Contributor' on the account"
USER_OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)
SA_ID=$(az storage account show --name "$SA_NAME" --resource-group "$RG_NAME" --query id -o tsv)
az role assignment create \
  --assignee "$USER_OBJECT_ID" \
  --role "Storage Blob Data Contributor" \
  --scope "$SA_ID" \
  --output none

cat << DONE

============================================================
Backend ready. Update backend.tf with:

  resource_group_name  = "$RG_NAME"
  storage_account_name = "$SA_NAME"
  container_name       = "$CONTAINER_NAME"
  key                  = "azure-multienv.tfstate"
  use_azuread_auth     = true

Then run: terraform init
============================================================
DONE
