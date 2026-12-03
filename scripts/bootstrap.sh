#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <ResourceGroup> <ClusterName>"
  exit 1
fi

RESOURCE_GROUP="$1"
CLUSTER_NAME="$2"

echo -e "\033[0;36m1. Fetching AKS credentials...\033[0m"
az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$CLUSTER_NAME" \
  --overwrite-existing

echo -e "\033[0;36m2. Installing ArgoCD...\033[0m"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo -e "\033[0;36m3. Waiting for ArgoCD server...\033[0m"
kubectl rollout status deployment/argocd-server -n argocd --timeout=300s

echo -e "\033[0;36m4. Applying Root App-of-Apps...\033[0m"
kubectl apply -f gitops/bootstrap/root-app.yaml

echo -e "\033[0;32mDone! Port-forward ArgoCD UI with: kubectl port-forward svc/argocd-server -n argocd 8080:443\033[0m"
