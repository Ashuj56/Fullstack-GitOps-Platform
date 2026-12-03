param(
    [Parameter(Mandatory=$true)]
    [string]$ResourceGroup,
    [Parameter(Mandatory=$true)]
    [string]$ClusterName
)

$ErrorActionPreference = "Stop"

Write-Host "1. Fetching AKS credentials..." -ForegroundColor Cyan
az aks get-credentials --resource-group $ResourceGroup --name $ClusterName --overwrite-existing

Write-Host "2. Installing ArgoCD..." -ForegroundColor Cyan
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

Write-Host "3. Waiting for ArgoCD server..." -ForegroundColor Cyan
kubectl rollout status deployment/argocd-server -n argocd --timeout=300s

Write-Host "4. Applying Root App-of-Apps..." -ForegroundColor Cyan
kubectl apply -f gitops/bootstrap/root-app.yaml

Write-Host "Done! Port-forward ArgoCD UI with: kubectl port-forward svc/argocd-server -n argocd 8080:443" -ForegroundColor Green
