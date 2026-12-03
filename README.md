# Full-Stack GitOps & Observability Platform on AKS

Single-environment, production-structured platform deploying **React + FastAPI + Supabase Cloud** onto **Azure Kubernetes Service (AKS)** with:
- **Modular Terraform IaC** (`terraform/modules/`): Network, ACR, AKS (Workload Identity + Key Vault CSI Driver), Azure Key Vault, and GitHub Actions OIDC.
- **Azure Key Vault Secrets Provider**: Syncs Supabase secrets directly into Kubernetes via Workload Identity (no static secrets in Git or manual `kubectl create secret`).
- **Passwordless OIDC CI/CD** (`.github/workflows/`): GitHub Actions authenticates to Azure via `azure/login@v2` OIDC federation.
- **ArgoCD App-of-Apps** (`gitops/`): Manages `ingress-nginx`, `cert-manager` (Let's Encrypt), `kube-prometheus-stack` (Prometheus + Grafana), and the `fullstack-app` Helm chart.

## Run Locally

### 1. Backend (FastAPI)
Create `apps/backend/.env` with your Supabase Cloud credentials:
```env
SUPABASE_URL=https://<your-project>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
```
Install dependencies, run tests, and start the API server:
```powershell
cd apps/backend
python -m pip install -r requirements.txt
$env:PYTHONPATH="."; python -m pytest tests -v
uvicorn app.main:app --reload --port 8000
```
- API Health: `http://localhost:8000/api/health`
- Prometheus Metrics: `http://localhost:8000/metrics`

### 2. Frontend (React + Vite)
Create `apps/frontend/.env` (optional if using backend-only Supabase):
```env
VITE_SUPABASE_URL=https://<your-project>.supabase.co
VITE_SUPABASE_ANON_KEY=<your-anon-key>
```
Install dependencies and start the dev server (proxies `/api` to `http://localhost:8000`):
```powershell
cd apps/frontend
npm install
npm run dev
```
- Frontend UI: `http://localhost:5173`

---

## Quick Start (AKS Deployment)

### 1. Provision Azure Infrastructure
```powershell
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your project_name and github_repository (owner/repo)
terraform init
terraform apply
```

### 2. Populate Supabase Secrets in Azure Key Vault
Create a `items` table in Supabase Cloud:
```sql
create table if not exists items (
  id bigint generated always as identity primary key,
  title text not null,
  description text default '',
  created_at timestamptz default now()
);
```
Store your Supabase credentials in the provisioned Key Vault:
```powershell
az keyvault secret set --vault-name <key_vault_name> --name supabase-url --value "https://<project>.supabase.co"
az keyvault secret set --vault-name <key_vault_name> --name supabase-anon-key --value "<anon-key>"
az keyvault secret set --vault-name <key_vault_name> --name supabase-service-role-key --value "<service-role-key>"
```

### 3. Configure GitOps & GitHub OIDC Variables
1. Update `repoURL` in `gitops/bootstrap/root-app.yaml` and `gitops/apps/*.yaml` to your repository URL.
2. Update `gitops/charts/fullstack-app/values.yaml` with `tenantId`, `keyVaultName`, `workloadIdentityClientId`, `domain`, and ACR image names from `terraform output`.
3. In GitHub Repository **Settings → Variables → Actions**, add:
   - `AZURE_CLIENT_ID` (`github_oidc_client_id` output)
   - `AZURE_TENANT_ID` (`tenant_id` output)
   - `AZURE_SUBSCRIPTION_ID`
   - `ACR_NAME` & `ACR_LOGIN_SERVER`

### 4. Bootstrap ArgoCD on AKS
```powershell
./scripts/bootstrap.ps1 -ResourceGroup <resource_group_name> -ClusterName <aks_cluster_name>
```

### 5. Access Dashboards
- **ArgoCD UI**: `kubectl port-forward svc/argocd-server -n argocd 8080:443`
- **Grafana UI**: `kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80` (check **FastAPI & Full-Stack Observability** dashboard)
