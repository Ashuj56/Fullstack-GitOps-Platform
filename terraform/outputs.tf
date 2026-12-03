output "resource_group_name" {
  description = "Name of the provisioned Azure Resource Group."
  value       = module.network.resource_group_name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster."
  value       = module.aks.cluster_name
}

output "acr_login_server" {
  description = "ACR login server URL for container image pushes."
  value       = module.acr.login_server
}

output "key_vault_name" {
  description = "Name of the Azure Key Vault storing application secrets."
  value       = module.keyvault.key_vault_name
}

output "tenant_id" {
  description = "Azure AD Tenant ID (needed for Helm SecretProviderClass and GitHub OIDC)."
  value       = data.azurerm_client_config.current.tenant_id
}

output "app_workload_identity_client_id" {
  description = "Client ID of the Managed Identity bound to the app ServiceAccount."
  value       = module.keyvault.workload_identity_client_id
}

output "github_oidc_client_id" {
  description = "Client ID to set as AZURE_CLIENT_ID in GitHub Actions secrets/vars."
  value       = module.oidc.client_id
}
