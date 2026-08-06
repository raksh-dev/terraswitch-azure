variable "name" {
  description = "Globally-unique storage account name (3-24 lowercase alphanumeric characters)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Storage account name must be 3-24 lowercase alphanumeric characters."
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

variable "account_tier" {
  description = "Storage account tier (Standard or Premium)."
  type        = string
  default     = "Standard"
}

variable "account_replication_type" {
  description = "Replication type: LRS, ZRS, GRS, RAGRS, etc."
  type        = string
  default     = "LRS"
}

variable "allowed_ip_ranges" {
  description = "Public IP CIDRs allowed through the firewall."
  type        = list(string)
  default     = []
  sensitive   = true
}

variable "allowed_subnet_ids" {
  description = "Subnet IDs allowed through the firewall (require Microsoft.Storage service endpoint)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to the storage account."
  type        = map(string)
  default     = {}
}
