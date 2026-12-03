# Full-Stack GitOps & Observability on AKS

This project deploys a **React + FastAPI + Supabase** web application onto **Azure Kubernetes Service (AKS)** using **Terraform**, **GitHub Actions (OIDC)**, **ArgoCD**, **Azure Key Vault**, **NGINX Ingress + Cert-Manager**, and **Prometheus + Grafana**.

Post-deployment test results and screenshots are documented in the **[Test Report](./Test%20Report.md)**.

---

## Architecture

![Architecture Diagram](./docs/Architecture%20diagram.jpg)



---

## What's Inside

- **`terraform/`** — Modular Terraform setup (`network`, `acr`, `aks`, `keyvault`, `oidc`) for provisioning the cluster, registry, Key Vault, and passwordless GitHub OIDC identity.
- **`apps/backend/`** — FastAPI service connected to Supabase Cloud, exposing `/api/health`, `/api/items`, and `/metrics` for Prometheus.
- **`apps/frontend/`** — React + Vite (TypeScript) UI served by Nginx.
- **`gitops/`** — ArgoCD App-of-Apps setup managing `ingress-nginx`, `cert-manager`, `kube-prometheus-stack`, a custom Grafana dashboard, and the `fullstack-app` Helm chart.
- **`.github/workflows/`** — CI/CD workflows using `azure/login@v2` with OIDC (no static Azure credentials).

---

## Run Locally

### 1. Backend (FastAPI)

Create `apps/backend/.env`:
```env
SUPABASE_URL=https://<your-project>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
```

Install packages, run unit tests, and start the API:
```powershell
cd apps/backend
python -m pip install -r requirements.txt
$env:PYTHONPATH="."; python -m pytest tests -v
uvicorn app.main:app --reload --port 8000
```
- Health check: `http://localhost:8000/api/health`
- Metrics: `http://localhost:8000/metrics`

### 2. Frontend (React + Vite)

Create `apps/frontend/.env` (optional if using backend-only Supabase):
```env
VITE_SUPABASE_URL=https://<your-project>.supabase.co
VITE_SUPABASE_ANON_KEY=<your-anon-key>
```

Start the dev server (proxies `/api` to port `8000`):
```powershell
cd apps/frontend
npm install
npm run dev
```
- App URL: `http://localhost:5173`

---

## Deploy to AKS

### 1. Provision Azure Infrastructure
```powershell
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Update project_name and github_repository in terraform.tfvars
terraform init
terraform apply
```

### 2. Set Up Supabase Table & Key Vault Secrets
Run this SQL in your Supabase SQL Editor:
```sql
create table if not exists items (
  id bigint generated always as identity primary key,
  title text not null,
  description text default '',
  created_at timestamptz default now()
);
```

Add the Supabase credentials to Azure Key Vault:
```powershell
az keyvault secret set --vault-name <key_vault_name> --name supabase-url --value "https://<project>.supabase.co"
az keyvault secret set --vault-name <key_vault_name> --name supabase-anon-key --value "<anon-key>"
az keyvault secret set --vault-name <key_vault_name> --name supabase-service-role-key --value "<service-role-key>"
```

### 3. Update Repo & GitHub Variables
1. Set your `repoURL` in `gitops/bootstrap/root-app.yaml` and `gitops/apps/*.yaml`.
2. Fill in `tenantId`, `keyVaultName`, `workloadIdentityClientId`, `domain`, and ACR image paths in `gitops/charts/fullstack-app/values.yaml` using the `terraform output` values.
3. Add these variables in GitHub **Settings → Variables → Actions**:
   - `AZURE_CLIENT_ID` (`github_oidc_client_id`)
   - `AZURE_TENANT_ID` (`tenant_id`)
   - `AZURE_SUBSCRIPTION_ID`
   - `ACR_NAME` & `ACR_LOGIN_SERVER`

### 4. Bootstrap ArgoCD
```powershell
./scripts/bootstrap.ps1 -ResourceGroup <resource_group_name> -ClusterName <aks_cluster_name>
```

### 5. Open Dashboards
- **ArgoCD:** `kubectl port-forward svc/argocd-server -n argocd 8080:443`
- **Grafana:** `kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80`

---

## Screenshots

**Live Application (React + FastAPI + Supabase)**
![Live Application](./docs/Live%20App.png)

**GitHub Actions (OIDC CI/CD)**
![GitHub Actions](./docs/Main2.png)

**ArgoCD Applications**
![ArgoCD Dashboard](./docs/Main3.png)

**AKS Workloads & Resource Visualizer (Azure Portal)**
![AKS Resource Visualizer](./docs/Main4.png)
![AKS Workloads](./docs/Main5.png)

**Supabase Table Editor**
![Supabase Table Editor](./docs/Main6.png)

---

## Results & Verification

- **Load Test (`ab -n 5000 -c 50`):** 5,000/5,000 HTTPS requests succeeded (`0` failed), **365ms** median processing time (`396ms` mean).
- **Cluster Utilization Under Load:** **0.895%** CPU (of requests) / **0.179%** CPU (of limits), **25.8%** memory (of requests) / **6.44%** memory (of limits) in the `app` namespace.
- **Pod Recovery:** Deleted pods recreated and reached `Running 1/1` in **11–13s** with zero downtime.
- **CI/CD Pipeline:** End-to-end test, OIDC login, ACR build/push, and GitOps tag update completed in **1m 28s** with **0** static secrets stored.

See **[Test Report.md](./Test%20Report.md)** for full details and screenshots of pod recovery, ArgoCD drift self-healing, load testing, and OIDC CI/CD rollbacks.
