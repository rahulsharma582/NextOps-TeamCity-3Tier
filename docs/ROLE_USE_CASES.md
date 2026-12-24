# Job-description use cases mapped to this platform

This project is a hands-on reference for the recurring requirements in the Azure DevOps, Cloud Platform/SRE, infrastructure security and secrets/IAM roles Rahul has been targeting. The scenarios below describe what the repository is intended to demonstrate; they are not claims of a live enterprise deployment.

## 1. Senior Azure DevOps Engineer — release engineering

**Business scenario:** A product team ships a React frontend and FastAPI service to multiple environments. The team needs repeatable builds, security checks, immutable images and controlled releases.

**Repository implementation**
- TeamCity Kotlin DSL owns CI: backend tests, frontend build, Terraform validation, Trivy scans and conditional image publication to Azure Container Registry.
- Release metadata records the source commit and immutable image references.
- Octopus Deploy owns Dev → QA → Prod promotion, environment variables and approvals.
- Terraform provisions infrastructure independently; application release jobs do not run Terraform apply.

**Interview walkthrough:** Explain the CI/CD responsibility split, artifact traceability, failure gates, secure parameters and why the same image digest should be promoted between environments.

## 2. Cloud Platform Operations / SRE — service reliability

**Business scenario:** Operate a three-tier service across VM, Azure App Service or private AKS targets while keeping data services private and deployments observable.

**Repository implementation**
- Terraform environment roots and reusable modules describe network, compute, registry, Key Vault, PostgreSQL and monitoring resources.
- Kubernetes manifests include Deployments, Services, resource requests/limits, probes, HPA and an Ingress template.
- Deployment scripts include target selection and post-deployment smoke checks.
- Private endpoints, private DNS and worker network connectivity are documented for supported targets.

**Operational exercise:** Introduce a failed health check or unavailable database dependency, inspect deployment output, identify the failing tier, restore service and document an incident timeline and corrective action.

**Not yet demonstrated:** No live Azure deployment, production SLO, alert firing, Argo CD reconciliation or incident exercise is claimed. Argo CD/ApplicationSets, Grafana dashboards, SLO/error-budget automation, backup-restore drills and DR evidence remain follow-up work.

## 3. Azure Infrastructure / DevSecOps — secure landing and change control

**Business scenario:** A platform team must provision repeatable Azure environments and prevent insecure infrastructure changes from reaching production.

**Repository implementation**
- Terraform modules separate resource provisioning from environment configuration.
- TeamCity performs Terraform formatting/validation and Trivy IaC/container scanning.
- Azure identities receive scoped registry and deployment permissions; managed identity is preferred for Azure-hosted workloads.
- Security guidance covers private PostgreSQL, Key Vault networking, SSH access boundaries and Terraform state sensitivity.
- Octopus lifecycle approvals separate QA and production promotion.

**Interview walkthrough:** Explain least privilege, OIDC/workload identity, state-file protection, secret handling, image scanning and the difference between a successful CI run and an approved infrastructure change.

**Not yet demonstrated:** CIS L1/L2 host hardening, Defender for Cloud/Sentinel integration, automated patch compliance, full vulnerability remediation evidence and a live security approval are not claimed.

## 4. Secrets and IAM architecture — cross-platform identity

**Business scenario:** Applications and deployment workers need access to registries, databases and Azure resources without storing long-lived credentials in source code.

**Repository implementation**
- Key Vault and managed-identity patterns are represented in Terraform and security documentation.
- ACR push and pull permissions are separated by workload identity.
- Octopus sensitive variables and TeamCity secure parameters are used for deployment-only credentials.
- The security guide explicitly calls out Terraform state as sensitive when secrets are passed through Terraform.

**Extension exercise:** Replace any remaining static deployment credential with workload identity federation or a managed identity, scope permissions to the target resource, and verify that logs and artifacts contain no secret values.

**Not yet demonstrated:** AWS IAM/STS, AWS Secrets Manager, HashiCorp Vault, PAM, cross-cloud federation and automated secret rotation are outside the current Azure-focused implementation.

## 5. Validation and evidence

Before presenting this as production experience, run and retain evidence for:
1. Backend unit/integration tests and frontend production build.
2. Terraform fmt, init (with a safe validation backend strategy) and validate for each environment.
3. Trivy/IaC and container scans with findings reviewed.
4. TeamCity CI on a configured agent.
5. Octopus Dev deployment and smoke test, followed by a separately approved QA/Prod promotion.
6. Restore, monitoring and incident-response exercises.

No cloud resources are created by this documentation change. Do not apply Terraform or deploy to a subscription without an explicit plan review and approval.
