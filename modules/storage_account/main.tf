resource "azurerm_storage_account" "this" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type
  account_kind             = "StorageV2"

  # ---------------- Security best practices ----------------
  https_traffic_only_enabled      = true          # HTTPS only
  min_tls_version                 = "TLS1_2"      # modern TLS
  allow_nested_items_to_be_public = false         # no anonymous blob access
  shared_access_key_enabled       = true          # set false if fully AAD-based
  public_network_access_enabled   = true          # gated by network_rules below

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  network_rules {
    default_action             = "Deny"           # deny by default
    bypass                     = ["AzureServices"]
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  tags = var.tags
}
