# NextOps TeamCity + Octopus 3-Tier Platform

A React + FastAPI + PostgreSQL reference application with Azure Terraform foundations, TeamCity CI and Octopus Deploy CD.

## Repository structure

```text
applications/
  frontend/                 # React + Vite UI served by Nginx
  backend/                  # FastAPI API, DB readiness and tests
compose.yaml                # Local three-tier stack
deployment/
  vm/                       # VM Docker Compose deployment
  paas/                     # App Service architecture notes
  kubernetes/               # AKS Deployments, Services, HPA and Ingress
  octopus/                  # Octopus release scripts and deployment handoff
.teamcity/settings.kts      # TeamCity validation/build/release pipeline
terraform/
  modules/                  # Resource group, network, monitoring, ACR,
                            # Key Vault, PostgreSQL, VM, App Service and AKS
  environments/{dev,qa,prod}/ # Independent Terraform roots
docs/                       # Architecture, security, operations and CI/CD
scripts/                    # Local test helper
```

## Local run

1. Copy `.env.example` to `.env`.
2. Set a strong `POSTGRES_PASSWORD` and matching `DATABASE_URL`.
3. Run `docker compose up --build`.
4. Open frontend at `http://localhost:8080`; API docs are proxied at `http://localhost:8080/docs`. The backend remains private on the Compose network.
5. Stop with `docker compose down`. `docker compose down -v` deletes the local database volume.

## CI/CD ownership

- **TeamCity (CI):** backend tests, frontend build, Terraform formatting/validation, Trivy scans, image build and digest publication to ACR. It creates an Octopus release and starts the Dev deployment when the secure Octopus parameters are configured.
- **Octopus Deploy (CD):** owns the Dev → QA → Prod lifecycle, environment-scoped variables, deployment workers, approvals, deployment history and promotion of the same digest-pinned image references.
- **Terraform:** provisions infrastructure separately. Application deployments must not run Terraform apply implicitly.

See `docs/TEAMCITY.md` and `deployment/octopus/README.md` for setup and required Octopus project variables/scripts. See [role-aligned use cases](docs/ROLE_USE_CASES.md) for practical interview scenarios mapped to Azure DevOps, SRE, DevSecOps and secrets/IAM responsibilities.

## Azure Terraform

Each environment is an independent Terraform root. Configure a remote state backend before using it:

```bash
cd terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive ../..
terraform validate
terraform plan
```

Each environment root now declares its own AzureRM 4.x provider configuration. Set `ARM_SUBSCRIPTION_ID` in the shell/TeamCity environment and authenticate with Azure CLI or workload identity before running a plan. For compute targets, set `teamcity_acr_pusher_object_id`; VM mode additionally needs `vm_acr_puller_object_id` and a pull-only Octopus ACR credential; App Service needs `appservice_deployer_object_id` and a unique `app_service_name_prefix`; private AKS needs `aks_deployer_object_id`. The roots always instantiate Resource Group, VNet/subnets and Log Analytics. Set `deployment_target` to `none`, `vm`, `appservice` or `aks` in environment tfvars; optional ACR, VM, App Service, AKS, private PostgreSQL and Key Vault modules are wired behind explicit flags. Examples default to `none` and disable data services to avoid accidental cost. VM runs PostgreSQL in its Compose stack (so keep `enable_data_services=false`), and requires `octopus_worker_subnet_cidr` so SSH is allowed only from the private Octopus worker network, plus NAT egress; App Service reuses one Linux plan for both Web Apps; App Service and AKS require private PostgreSQL data services. See `terraform/modules/README.md`.

## Current implementation status

- Application source, container definitions, local Compose stack and backend tests are committed.
- TeamCity Kotlin DSL includes backend tests, frontend build, Terraform formatting/validation, Trivy source/IaC and container-image scanning and conditional digest-pinned ACR publication + Octopus Dev release handoff. It still needs to be loaded and run on your TeamCity server with the documented agent tools and secure parameters.
- Octopus scripts cover release creation, VM/App Service/AKS deployment and smoke testing. The Octopus server-side project, environments, lifecycle, worker pool, Azure account, variables, deployment process and approvals must still be configured in your Octopus instance; no live Octopus deployment has been executed.
- Kubernetes manifests include namespace, Deployments, Services, resource requests/limits, probes, HPA and an Ingress template. Configure an ingress controller, DNS hostname and TLS secret before applying Ingress.
- Terraform modules are wired into Dev/QA/Prod roots with a single deployment target selector, private PostgreSQL/Key Vault networking, scoped ACR push/pull role assignments, App Service VNet integration with a private backend endpoint, and private VM egress. Terraform validation has not yet run on a real TeamCity agent, Terraform has not been planned/applied against your subscription, and no Azure resources have been created.

This is not yet a production-ready end-to-end platform. Do not apply infrastructure until environment wiring, security review, cost review and Terraform plan approval are complete.

## Security and cost

Never commit credentials, real tfvars, private keys, database URLs or Terraform state. Use TeamCity secure parameters, Octopus sensitive variables, Azure managed identity/RBAC and Key Vault private networking. AKS, VMs, managed PostgreSQL, public IPs and monitoring ingestion can incur ongoing charges. No cloud resources are created merely by pushing code.
