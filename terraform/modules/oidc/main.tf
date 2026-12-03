variable "project_name" {
  type = string
}

variable "resource_group_id" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "acr_id" {
  type = string
}

variable "github_repository" {
  type = string
}

variable "tags" {
  type = map(string)
}

# Passwordless Managed Identity for GitHub Actions OIDC
resource "azurerm_user_assigned_identity" "github" {
  name                = "id-${var.project_name}-github-oidc"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Trust GitHub Actions workflows running on the main branch
resource "azurerm_federated_identity_credential" "github_main" {
  name                = "fic-github-main"
  resource_group_name = var.resource_group_name
  parent_id           = azurerm_user_assigned_identity.github.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = "https://token.actions.githubusercontent.com"
  subject             = "repo:Ashuj56@177546286/Fullstack-GitOps-Platform@1481718042:ref:refs/heads/main"

}

resource "azurerm_role_assignment" "github_acr_push" {
  scope                = var.acr_id
  role_definition_name = "AcrPush"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
}

resource "azurerm_role_assignment" "github_rg_contributor" {
  scope                = var.resource_group_id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
}

output "client_id" {
  value = azurerm_user_assigned_identity.github.client_id
}
