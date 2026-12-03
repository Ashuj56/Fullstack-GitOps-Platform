variable "project_name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "tenant_id" {
  type = string
}

variable "aks_oidc_issuer_url" {
  type = string
}

variable "app_namespace" {
  type = string
}

variable "app_service_account_name" {
  type = string
}

variable "tags" {
  type = map(string)
}

locals {
  # Key Vault names must be 3-24 chars, alphanumeric and hyphens
  kv_name = substr("kv-${var.project_name}", 0, 24)
}

resource "azurerm_key_vault" "this" {
  name                       = local.kv_name
  location                   = var.location
  resource_group_name        = var.resource_group_name
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  tags                       = var.tags
}

# Managed Identity used by AKS pods via Workload Identity
resource "azurerm_user_assigned_identity" "app" {
  name                = "id-${var.project_name}-app"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_role_assignment" "kv_secrets_user" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
}

data "azurerm_client_config" "current" {}

resource "azurerm_role_assignment" "kv_secrets_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Bind the Managed Identity to the Kubernetes ServiceAccount in AKS
resource "azurerm_federated_identity_credential" "app" {
  name                = "fic-${var.project_name}-app"
  resource_group_name = var.resource_group_name
  parent_id           = azurerm_user_assigned_identity.app.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:${var.app_namespace}:${var.app_service_account_name}"
}

output "key_vault_name" {
  value = azurerm_key_vault.this.name
}

output "workload_identity_client_id" {
  value = azurerm_user_assigned_identity.app.client_id
}
