variable "project_name" {
  description = "Base name prefix for all Azure resources (lowercase alphanumeric and hyphens)."
  type        = string
  default     = "gitops-platform"
}

variable "location" {
  description = "Azure region where all resources will be deployed."
  type        = string
  default     = "eastus"
}

variable "aks_node_count" {
  description = "Number of worker nodes in the default AKS node pool."
  type        = number
  default     = 2
}

variable "aks_vm_size" {
  description = "VM size for the AKS default node pool."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "github_repository" {
  description = "GitHub repository in 'owner/repo' format for OIDC federated authentication."
  type        = string
  default     = "your-org/your-repo"
}

variable "app_namespace" {
  description = "Kubernetes namespace where the fullstack application and its ServiceAccount live."
  type        = string
  default     = "app"
}

variable "app_service_account_name" {
  description = "Kubernetes ServiceAccount name bound to the Azure Workload Identity."
  type        = string
  default     = "fullstack-app-sa"
}

variable "tags" {
  description = "Common tags applied to all Azure resources."
  type        = map(string)
  default = {
    Project   = "FullStack-GitOps-Platform"
    ManagedBy = "Terraform"
  }
}
