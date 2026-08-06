# ------------------------------------------------------------------------------
# Root input variables
# ------------------------------------------------------------------------------

variable "project" {
  description = "Short project name used as a prefix for all resource names (lowercase letters/numbers only)."
  type        = string
  default     = "tfdemo"

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.project))
    error_message = "project must be 3-10 lowercase alphanumeric characters."
  }
}

variable "location" {
  description = "Default Azure region. Can be overridden per environment in locals.tf."
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Extra tags applied to every resource."
  type        = map(string)
  default     = {}
}

# ------------------------------------------------------------------------------
# Security-sensitive inputs — never hardcode values for these.
# Provide them via TF_VAR_* environment variables, a *.auto.tfvars file that is
# git-ignored, or your CI secret store.
# ------------------------------------------------------------------------------

variable "kv_admin_object_id" {
  description = "Azure AD object ID granted Key Vault Administrator on the vault. Leave empty to default to the identity running Terraform."
  type        = string
  default     = ""
  sensitive   = true
}

variable "allowed_ip_ranges" {
  description = "Public IP CIDR ranges allowed through Storage/Key Vault network ACLs (e.g. your office IP). Empty list = deny-by-default with Azure services bypass."
  type        = list(string)
  default     = []
  sensitive   = true
}
