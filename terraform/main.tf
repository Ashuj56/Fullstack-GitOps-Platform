data "azurerm_client_config" "current" {}

# 1. Core Networking (Resource Group, VNet, AKS Subnet)
module "network" {
  source = "./modules/network"

  project_name = var.project_name
  location     = var.location
  tags         = var.tags
}

# 2. Azure Container Registry (Private image storage)
module "acr" {
  source = "./modules/acr"

  project_name        = var.project_name
  resource_group_name = module.network.resource_group_name
  location            = var.location
  tags                = var.tags
}

# 3. AKS Cluster (OIDC + Workload Identity + Key Vault CSI Driver + AcrPull)
module "aks" {
  source = "./modules/aks"

  project_name        = var.project_name
  resource_group_name = module.network.resource_group_name
  location            = var.location
  aks_subnet_id       = module.network.aks_subnet_id
  acr_id              = module.acr.acr_id
  node_count          = var.aks_node_count
  vm_size             = var.aks_vm_size
  tags                = var.tags
}

# 4. Azure Key Vault + App Workload Identity (Syncs secrets into AKS without static keys)
module "keyvault" {
  source = "./modules/keyvault"

  project_name             = var.project_name
  resource_group_name      = module.network.resource_group_name
  location                 = var.location
  tenant_id                = data.azurerm_client_config.current.tenant_id
  aks_oidc_issuer_url      = module.aks.oidc_issuer_url
  app_namespace            = var.app_namespace
  app_service_account_name = var.app_service_account_name
  tags                     = var.tags
}

# 5. GitHub Actions OIDC Identity (Passwordless CI/CD authentication)
module "oidc" {
  source = "./modules/oidc"

  project_name        = var.project_name
  resource_group_id   = module.network.resource_group_id
  resource_group_name = module.network.resource_group_name
  location            = var.location
  acr_id              = module.acr.acr_id
  github_repository   = var.github_repository
  tags                = var.tags
}
