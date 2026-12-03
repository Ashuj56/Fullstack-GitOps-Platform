# Post-Deployment Test Report

> Back to **[README.md](./README.md)**

This report covers the checks we ran on the live AKS deployment to verify pod recovery, ArgoCD self-healing, traffic handling under load, and CI/CD rollbacks.

## Cluster Details

- **Resource Group:** `rg-fullstack-gitops-platform`
- **Ingress Endpoint:** `http://app.20.24.246.38.nip.io` (NGINX Ingress IP: `20.24.246.38`)
- **Workloads (`app` namespace):** React frontend (`2` replicas), FastAPI backend (`2` replicas)
- **Secrets:** Synced from Azure Key Vault via AKS Workload Identity CSI Driver
- **GitOps & Monitoring:** ArgoCD (`argocd` namespace), Prometheus + Grafana (`monitoring` namespace)

---

## Measured Results

| Metric | Observed Value | Source |
| --- | --- | --- |
| Load test (`ab -n 5000 -c 50`) | **5,000 / 5,000** succeeded (`0` failed) | `ab` benchmark |
| Server processing latency | **365ms** median (`396ms` mean) | `ab` connection times |
| Pod CPU usage under load | **0.895%** of requests (**0.179%** of limits) | Grafana (`app` namespace) |
| Pod memory usage under load | **25.8%** of requests (**6.44%** of limits) | Grafana (`app` namespace) |
| Pod crash recovery time | **11–13s** to `Running 1/1` (`0` downtime) | `kubectl get pods -n app -w` |
| OIDC CI/CD pipeline duration | **1m 28s** (test, build, ACR push, GitOps sync) | GitHub Actions |
| Static secrets in Git / K8s | **0** (Entra ID OIDC + Key Vault CSI) | Repo & cluster config |

---

## Test Summary

| # | Test | Command / Action | Result |
| --- | --- | --- | --- |
| 1 | Backend pod crash recovery | `kubectl delete pod backend-69cfb7879c-grj95 -n app` | Passed — 0 downtime, pod recreated with Key Vault secrets |
| 2 | ArgoCD drift self-healing | `kubectl scale deployment frontend -n app --replicas=0` | Passed — ArgoCD flagged `OutOfSync` and restored 2 replicas |
| 3 | Load test & live metrics | `ab -n 5000 -c 50 http://app.20.24.246.38.nip.io/api/health` | Passed — 5,000/5,000 requests succeeded, spike visible in Grafana |
| 4 | OIDC CI/CD & rollback | Pushed commit to `main`, then rolled back in ArgoCD | Passed — OIDC pushed `:78430d7`, rolled out and reverted cleanly |

---

## 1. Backend Pod Recovery

Deleted one of the two running FastAPI backend pods (`backend-69cfb7879c-grj95`) while refreshing the live app in the browser.

```powershell
# Watch pods in app namespace
kubectl get pods -n app -w

# Delete one backend pod
kubectl delete pod backend-69cfb7879c-grj95 -n app
```

**Outcome:**
- Traffic automatically routed to the surviving replica (`backend-69cfb7879c-qszcc`).
- The ReplicaSet spun up a new pod within seconds, re-mounted `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` from Azure Key Vault, and passed `/api/health` checks.
- The frontend stayed up with no failed API calls.

**Screenshot:**
<!-- Add screenshot below -->
![Test 1 - Pod Recovery](./docs/Pod%20recovery1.png)

![Test 1 - Pod Recovery](./docs/Pod%20recovery2.png)

![Test 1 - Pod Recovery](./docs/Pod%20recovery3.png)

![Test 1 - Pod Recovery](./docs/Pod%20recovery2.png)

---

## 2. ArgoCD Drift Detection & Self-Healing

Manually scaled the `frontend` deployment down to `0` replicas using `kubectl` to test whether ArgoCD enforces the Git state (`replicas: 2`).

```powershell
kubectl scale deployment frontend -n app --replicas=0
```

**Outcome:**
- ArgoCD marked `fullstack-app` as `OutOfSync` as soon as the replica count changed.
- Because `selfHeal: true` is enabled, ArgoCD scaled the frontend back to `2` replicas on its own and returned to `Synced / Healthy`.

**Screenshot:**
<!-- Add screenshot below -->
![Test 2 - ArgoCD Self-Healing](./docs/Self%20heal1.png)

![Test 2 - ArgoCD Self-Healing](./docs/Self%20heal2.png)

![Test 2 - ArgoCD Self-Healing](./docs/Self%20heal3.png)

![Test 2 - ArgoCD Self-Healing](./docs/Self%20heal4.png)



---

## 3. Load Testing & Grafana Metrics

Sent 5,000 requests with 50 concurrent connections using ApacheBench (`ab`) while watching the **FastAPI & Full-Stack Observability** dashboard in Grafana (`http://localhost:3000`).

```bash
ab -n 5000 -c 50 http://app.20.24.246.38.nip.io/api/health
```

**Outcome:**
- NGINX Ingress balanced traffic across both backend pods with `0` failed requests (`5000/5000` succeeded).
- Prometheus scraped `/metrics` from FastAPI and Grafana displayed the RPS and P95 latency spike in real time.

**Screenshots:**
<!-- Add ab terminal screenshot below -->
**ApacheBench Output**
![Test 3A - ApacheBench Output](./docs/Load%20test1.png)

![Test 3A - ApacheBench Output](./docs/Load%20test2.png)

![Test 3A - ApacheBench Output](./docs/Load%20test3.png)

<!-- Add Grafana dashboard screenshot below -->
**Grafana Metrics**
![Test 3B - Grafana Metrics Spike](./docs/Load%20test4.png)

![Test 3B - Grafana Metrics Spike](./docs/Load%20test5.png)

![Test 3B - Grafana Metrics Spike](./docs/Load%20test6.png)

---

## 4. OIDC CI/CD Pipeline & Rollback

Pushed a frontend change to `main` to trigger `.github/workflows/ci-cd.yml`, then tested reverting to the previous revision from ArgoCD.

**Steps observed:**
1. GitHub Actions ran `pytest` and `npm run build`.
2. Logged into Azure via Entra ID OIDC (`azure/login@v2`) with no stored client secrets.
3. Built and pushed images tagged with the commit SHA (`:78430d7`) to ACR and updated `values.yaml`.
4. ArgoCD rolled out the new frontend pods, and an ArgoCD history rollback reverted cleanly to the prior version.

**Screenshots:**
<!-- Add GitHub Actions run screenshot below -->
**New Changes Deployed**
![Test 4A - GitHub Actions OIDC Run](./docs/Rollback1.png)

![Test 4A - GitHub Actions OIDC Run](./docs/Rollback2.png)

![Test 4A - GitHub Actions OIDC Run](./docs/Rollback3.png)

![Test 4A - GitHub Actions OIDC Run](./docs/Rollback4.png)

**Rollback**
![Test 4A - GitHub Actions OIDC Run](./docs/Rollback5.png)

![Test 4B - Live App on AKS](./docs/Live%20App.png)

![Test 4A - GitHub Actions OIDC Run](./docs/Rollback6.png)

![Test 4A - GitHub Actions OIDC Run](./docs/Rollback7.png)




---

## Note on GitHub OIDC Setup

GitHub's OIDC token uses a subject claim that includes numeric owner and repo IDs (`repo:Ashuj56@177546286/Fullstack-GitOps-Platform@1481718042:ref:refs/heads/main`). Matching that exact subject string in the Entra ID Federated Identity Credential is required for passwordless `azure/login@v2` to succeed.
