# Azure Multi-Environment Terraform Solution

A reusable, module-based Terraform codebase that deploys a **Resource Group**, **Storage Account**, **Virtual Network**, and **Azure Key Vault** to multiple environments (`dev`, `prod`, and bonus `test`) using **Terraform Workspaces** — with **remote state** stored in an Azure Storage Account backend and security best practices baked in.

---

## 1. Project Overview

### 1.1 What this codebase does

One copy of code, many environments. The active **Terraform workspace** (`terraform.workspace`) selects an environment profile from a lookup map in `locals.tf`. Switching from dev to prod is a one-line command — no code edits, no copied folders:

```
terraform workspace select prod && terraform apply
```

Each workspace gets its own isolated state file inside the same Azure Storage backend, so environments can never overwrite each other.

### 1.2 Repository structure

```
terraform-azure-multienv/
├── README.md                    # This file
├── .gitignore                   # Keeps state, tfvars, plans, creds out of git
├── versions.tf                  # Terraform + provider version pins, azurerm provider config
├── backend.tf                   # Remote state: azurerm backend (Azure Storage)
├── variables.tf                 # Root input variables (incl. sensitive ones)
├── locals.tf                    # Per-workspace environment profiles (dev/prod/test + fallback)
├── main.tf                      # Root composition — wires the 4 modules together
├── outputs.tf                   # Root outputs (sensitive ones marked as such)
├── terraform.tfvars.example     # Safe-to-commit template for local variable values
├── scripts/
│   └── bootstrap-backend.sh     # One-time script that creates the state Storage Account
└── modules/
    ├── resource_group/          # main.tf / variables.tf / outputs.tf
    ├── storage_account/         # main.tf / variables.tf / outputs.tf
    ├── virtual_network/         # main.tf / variables.tf / outputs.tf
    └── key_vault/               # main.tf / variables.tf / outputs.tf
```

### 1.3 How each file works

**`versions.tf`** — Pins Terraform ≥ 1.5 and the `azurerm` (~> 3.100) and `random` providers. The provider block contains **no credentials**; authentication comes from `az login`, `ARM_*` environment variables, or a managed identity in CI.

**`backend.tf`** — Configures the `azurerm` remote-state backend. State lives in a blob container in a dedicated storage account (created once by the bootstrap script). `use_azuread_auth = true` means Terraform authenticates to the backend with your Azure AD identity — no storage access keys stored anywhere. With workspaces, Terraform automatically writes one blob per workspace:

| Workspace | Blob name in container |
|---|---|
| default | `azure-multienv.tfstate` |
| dev | `azure-multienv.tfstateenv:dev` |
| prod | `azure-multienv.tfstateenv:prod` |
| test | `azure-multienv.tfstateenv:test` |

**`locals.tf`** — The heart of the workspace pattern. An `env_config` map holds one profile per environment (region, VNet CIDR, subnets, storage replication type, Key Vault SKU, purge protection, retention days). `local.config = lookup(env_config, terraform.workspace, default_config)` picks the right profile. The `default_config` fallback is what makes the **bonus** possible: any brand-new workspace (test, qa, staging…) deploys with sane defaults and zero code changes.

Environment differences at a glance:

| Setting | dev | prod | test |
|---|---|---|---|
| Region | eastus | eastus2 | westus2 |
| VNet CIDR | 10.10.0.0/16 | 10.20.0.0/16 | 10.30.0.0/16 |
| Storage replication | LRS | **GRS** | LRS |
| Key Vault SKU | standard | **premium** | standard |
| Purge protection | off | **on** | off |
| Soft-delete retention | 7 days | **90 days** | 7 days |

**`main.tf`** — Composes the four modules. It also creates a `random_string` suffix (stored in state, so it is stable per workspace) to guarantee globally-unique names for the Storage Account and Key Vault, and reads `azurerm_client_config` for the tenant ID and caller object ID. Module wiring shows real dependencies: the Storage Account and Key Vault firewall rules reference the `app` subnet ID output by the VNet module.

**`outputs.tf`** — Exposes resource names, IDs, endpoints, and the Key Vault URI. The storage account's `primary_access_key` output is marked `sensitive = true`, so Terraform redacts it in CLI output (`terraform output storage_primary_access_key` prints it only when explicitly requested with `-raw`).

**`modules/resource_group`** — Thinnest module: one `azurerm_resource_group` with name, location, and tags. Outputs id/name/location so downstream modules chain off it (creating an implicit dependency graph).

**`modules/virtual_network`** — Creates the VNet plus a subnet per entry of the `subnets` map (via `for_each`). Each subnet gets `Microsoft.Storage` and `Microsoft.KeyVault` **service endpoints** (required for the firewall rules on those services) and a baseline **NSG** that denies inbound traffic from the Internet.

**`modules/storage_account`** — StorageV2 account with security hardening: HTTPS-only traffic, minimum TLS 1.2, anonymous public blob access disabled, blob versioning + 7-day soft delete, and a network firewall with `default_action = "Deny"` that only allows the VNet's app subnet, optional operator IPs, and trusted Azure services. Its access key is exported as a `sensitive` output.

**`modules/key_vault`** — Key Vault with **RBAC authorization** (modern replacement for access policies), soft delete, environment-driven purge protection, and the same deny-by-default network ACLs. A `Key Vault Administrator` role assignment is granted to the operator identity (defaults to whoever runs Terraform). No secrets are created or hardcoded anywhere.

**`scripts/bootstrap-backend.sh`** — Terraform can't store its state in a storage account it hasn't created yet (chicken-and-egg), so this script uses the Azure CLI once to create the state resource group, storage account (TLS 1.2, HTTPS-only, no public blob access), the `tfstate` container, and grants you `Storage Blob Data Contributor` so Azure AD auth to the backend works.

### 1.4 Security best practices implemented

- **No hardcoded secrets anywhere.** No credentials in the provider block, no keys in the backend block (`use_azuread_auth = true`), no secret literals in any `.tf` file. Secrets flow in via `az login`, `ARM_*`/`TF_VAR_*` environment variables, or CI secret stores.
- **Sensitive variables and outputs.** `kv_admin_object_id` and `allowed_ip_ranges` inputs and the `primary_access_key`/`admin_object_id` values are marked `sensitive = true`, so Terraform redacts them from plans, applies, and logs.
- **`.gitignore`** excludes `*.tfstate*` (state can contain secrets in plain text), `*.tfvars` (only the sanitized `.example` is committed), plan files, `.terraform/`, and credential files.
- **Hardened resources:** TLS 1.2 + HTTPS-only storage, no anonymous blob access, deny-by-default network firewalls on Storage and Key Vault, NSGs on every subnet, Key Vault soft delete + RBAC, purge protection in prod.
- **Remote state with locking.** The azurerm backend uses blob leases for state locking, preventing two people/pipelines from corrupting state concurrently.
- **Validation blocks** on naming inputs catch invalid values at plan time.

---

## 2. Step-by-Step: Running the Project

### Prerequisites

- [Terraform ≥ 1.5](https://developer.hashicorp.com/terraform/install)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
- An Azure subscription with rights to create resources and role assignments

### Step 0 — Authenticate to Azure

```bash
az login
az account set --subscription "<your-subscription-id>"
```

### Step 1 — Bootstrap the remote-state backend (one time only)

```bash
chmod +x scripts/bootstrap-backend.sh
./scripts/bootstrap-backend.sh
```

The script prints the generated storage account name. Copy it into `backend.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstate12345"   # <-- value printed by the script
    container_name       = "tfstate"
    key                  = "azure-multienv.tfstate"
    use_azuread_auth     = true
  }
}
```

### Step 2 — Initialize Terraform

```bash
terraform init
```

This downloads the providers, installs the modules, and connects to the remote backend.

### Step 3 — (Optional) Provide local variable values

```bash
cp terraform.tfvars.example terraform.tfvars   # git-ignored
# edit terraform.tfvars, or use environment variables instead:
export TF_VAR_allowed_ip_ranges='["<your-public-ip>/32"]'
```

Tip: `curl -s ifconfig.me` prints your public IP. Adding it lets you browse the Storage Account and Key Vault in the portal despite the deny-by-default firewall.

### Step 4 — Create the workspaces

```bash
terraform workspace list          # shows: * default
terraform workspace new dev
terraform workspace new prod
```

### Step 5 — Deploy DEV

```bash
terraform workspace select dev
terraform plan  -out=tfplan
terraform apply tfplan
```

Expect ~10 resources: resource group, VNet, 2 subnets, 2 NSGs, 2 NSG associations, storage account, key vault, role assignment, random suffix.

### Step 6 — Deploy PROD (same code, different workspace)

```bash
terraform workspace select prod
terraform plan  -out=tfplan
terraform apply tfplan
```

Notice in the plan: region `eastus2`, `GRS` replication, `premium` Key Vault SKU, purge protection on — all driven purely by the workspace name.

### Step 7 — Inspect outputs

```bash
terraform output                                   # sensitive values shown as (sensitive)
terraform output -raw storage_primary_access_key   # explicit reveal only
```

### Step 8 — Demonstrate the state commands

Run these in any workspace (e.g. dev):

**`terraform state list`** — lists every resource tracked in the *current workspace's* state:

```bash
$ terraform state list
data.azurerm_client_config.current
random_string.suffix
module.key_vault.azurerm_key_vault.this
module.key_vault.azurerm_role_assignment.kv_admin
module.resource_group.azurerm_resource_group.this
module.storage_account.azurerm_storage_account.this
module.virtual_network.azurerm_network_security_group.this["app"]
module.virtual_network.azurerm_network_security_group.this["data"]
module.virtual_network.azurerm_subnet.this["app"]
module.virtual_network.azurerm_subnet.this["data"]
module.virtual_network.azurerm_subnet_network_security_group_association.this["app"]
module.virtual_network.azurerm_subnet_network_security_group_association.this["data"]
module.virtual_network.azurerm_virtual_network.this
```

**`terraform state show <address>`** — prints all recorded attributes of one resource:

```bash
$ terraform state show module.resource_group.azurerm_resource_group.this
# module.resource_group.azurerm_resource_group.this:
resource "azurerm_resource_group" "this" {
    id       = "/subscriptions/xxxx/resourceGroups/rg-tfdemo-dev"
    location = "eastus"
    name     = "rg-tfdemo-dev"
    tags     = {
        "environment" = "dev"
        "managed_by"  = "terraform"
        ...
    }
}
```

Sensitive attributes (e.g. on the storage account) appear as `(sensitive value)`.

**`terraform state pull`** — downloads the raw remote state JSON from the Azure blob to stdout:

```bash
terraform state pull                          # full JSON to the terminal
terraform state pull | jq '.terraform_version, .serial, (.resources | length)'
```

> The pulled JSON can contain secrets — never commit it or paste it into tickets. That's exactly why `*.tfstate*` is in `.gitignore`.

Switch workspaces and repeat `terraform state list` to prove the states are fully isolated:

```bash
terraform workspace select prod && terraform state list
```

### Step 9 — BONUS: third environment (test) with zero code changes

```bash
terraform workspace new test
terraform plan
terraform apply
```

That's it. `locals.tf` already contains a `test` profile, and even if it didn't, the `default_config` fallback means **any** new workspace name deploys successfully — the whole point of the workspace pattern. Verify all three environments exist:

```bash
terraform workspace list
#   default
#   dev
#   prod
# * test

az group list --query "[?starts_with(name,'rg-tfdemo')].{name:name,location:location}" -o table
```

### Step 10 — Clean up

Destroy each environment from its own workspace:

```bash
for ws in dev prod test; do
  terraform workspace select $ws
  terraform destroy -auto-approve
done

# workspaces can only be deleted when empty and not active
terraform workspace select default
terraform workspace delete dev
terraform workspace delete prod
terraform workspace delete test
```

Note: prod's Key Vault has purge protection enabled, so after destroy it remains soft-deleted (unpurgeable) for the retention period — this is by design.

---

## 3. Quick Reference — Common Commands

| Task | Command |
|---|---|
| List workspaces | `terraform workspace list` |
| Create workspace | `terraform workspace new <name>` |
| Switch workspace | `terraform workspace select <name>` |
| Show current workspace | `terraform workspace show` |
| Format code | `terraform fmt -recursive` |
| Validate code | `terraform validate` |
| List state resources | `terraform state list` |
| Inspect one resource | `terraform state show <address>` |
| Download raw state | `terraform state pull` |

## 4. Extending the Project

- **New environment:** `terraform workspace new staging` — optionally add a `staging` profile to `locals.tf` for custom sizing.
- **New resource type:** add a folder under `modules/`, wire it in `main.tf`, expose outputs.
- **CI/CD:** run `init → workspace select → plan → apply` in a pipeline authenticating via OIDC/managed identity (`ARM_USE_OIDC=true`) — no long-lived secrets.
