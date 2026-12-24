# NextOps TeamCity 3-Tier Platform

React + FastAPI + PostgreSQL reference application with TeamCity CI/CD and Terraform environment roots for Azure.

## Repository structure

```text
applications/
  frontend/                 # React + Vite UI, Nginx container
  backend/                  # FastAPI service, health/readiness API, tests
compose.yaml                # Local 3-tier stack
deployment/
  vm/                       # Docker Compose deployment on Azure VMs
  paas/                     # App Service + managed PostgreSQL deployment notes
  kubernetes/               # AKS namespace, Deployments, Services, HPA, Ingress
.teamcity/settings.kts      # TeamCity Kotlin DSL validation build
terraform/
  modules/
    resource-group/         # Reusable resource group module
    network/                # VNet and for_each subnet module
    monitoring/             # Log Analytics module
  environments/
    dev/                    # Independent Terraform root and tfvars example
    qa/
    prod/
docs/                       # Architecture, TeamCity, security, operations
scripts/                    # Local test helper
```

## Local run

1. Copy `.env.example` to `.env`.
2. Change `POSTGRES_PASSWORD` and make `DATABASE_URL` use the same password.
3. Run `docker compose up --build`.
4. Open frontend at http://localhost:8080, API docs at http://localhost:8000/docs and health at http://localhost:8000/health.
5. Stop with `docker compose down`. `docker compose down -v` deletes the local database volume.

## Azure Terraform

Authenticate using `az login`. Configure a remote state backend before running Terraform. From one environment directory:

```bash
cd terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Review the plan and cost before apply. Repeat independently for QA or prod. Real tfvars, secrets and state files are excluded from Git.

## Deployment coverage and current implementation status

- **VM:** Docker Compose deployment definition is included; VM/network/NSG/ACR Terraform provisioning and automated VM release are not yet implemented.
- **PaaS:** target architecture is documented; App Service and PostgreSQL Terraform modules/release pipeline are not yet implemented.
- **AKS:** Kubernetes namespace, frontend/backend Deployments and Services, plus backend HPA manifests are included; AKS/ACR Terraform provisioning, ingress, Key Vault CSI and release automation are not yet implemented.
- **TeamCity:** Kotlin DSL validation build is included. Add secure parameters, image build/push, environment deployment configurations and manual QA/prod approval gates in TeamCity after configuring Azure identity and registry.

The Terraform modules currently provision only a resource group, VNet/subnets and Log Analytics workspace. This is a starter foundation, not yet a complete deployable Azure stack.

## Security

Use TeamCity secure parameters and Azure Key Vault/workload identity. Never commit credentials, .env, real terraform.tfvars, private keys or Terraform state. Read `docs/SECURITY.md` and `docs/OPERATIONS.md`.

## Cost warning

AKS, VMs, managed PostgreSQL, NAT Gateway, Log Analytics ingestion and public IPs can create ongoing charges. No Azure resources are created by this repository until you explicitly run Terraform apply.
