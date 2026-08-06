variable "name" {
  description = "Globally-unique Key Vault name (3-24 alphanumeric characters and dashes)."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$", var.name))
    error_message = "Key Vault name must be 3-24 characters, start with a letter, and contain only letters, numbers, and dashes."
  }
}

variable "resource_group_name" {
  description = "Resource group to deploy into."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tenant_id" {
  description = "Azure AD tenant ID the vault is attached to."
  type        = string
}

variable "sku_name" {
  description = "Key Vault SKU: standard or premium."
  type        = string
  default     = "standard"
}

variable "purge_protection_enabled" {
  description = "Enable purge protection (recommended true in prod; blocks permanent deletion)."
  type        = bool
  default     = false
}

variable "soft_delete_retention_days" {
  description = "Days a deleted vault/secret is recoverable (7-90)."
  type        = number
  default     = 7
}

variable "admin_object_id" {
  description = "Azure AD object ID granted the Key Vault Administrator role."
  type        = string
  sensitive   = true
}

variable "allowed_ip_ranges" {
  description = "Public IP CIDRs allowed through the firewall."
  type        = list(string)
  default     = []
  sensitive   = true
}

variable "allowed_subnet_ids" {
  description = "Subnet IDs allowed through the firewall (require Microsoft.KeyVault service endpoint)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to the Key Vault."
  type        = map(string)
  default     = {}
}
