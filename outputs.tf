# ------------------------------------------------------------------------------
# Root outputs
# ------------------------------------------------------------------------------

output "environment" {
  description = "Active Terraform workspace / environment."
  value       = local.environment
}

output "resource_group_name" {
  description = "Name of the resource group."
  value       = module.resource_group.name
}

output "resource_group_location" {
  description = "Azure region of the resource group."
  value       = module.resource_group.location
}

output "vnet_id" {
  description = "Resource ID of the virtual network."
  value       = module.virtual_network.id
}

output "subnet_ids" {
  description = "Map of subnet name => subnet ID."
  value       = module.virtual_network.subnet_ids
}

output "storage_account_name" {
  description = "Name of the storage account."
  value       = module.storage_account.name
}

output "storage_primary_blob_endpoint" {
  description = "Primary blob endpoint of the storage account."
  value       = module.storage_account.primary_blob_endpoint
}

output "storage_primary_access_key" {
  description = "Primary access key of the storage account. Marked sensitive — hidden in CLI output."
  value       = module.storage_account.primary_access_key
  sensitive   = true
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = module.key_vault.name
}

output "key_vault_uri" {
  description = "URI of the Key Vault."
  value       = module.key_vault.vault_uri
}
