# NextOps TeamCity 3-Tier Platform

A reference implementation of a React + FastAPI + PostgreSQL application with TeamCity CI/CD and Azure infrastructure for dev, qa and prod.

## Repository status

The repository is being bootstrapped in stages. The target design supports three selectable Azure deployment modes: `vm`, `paas`, and `aks`. Infrastructure is opt-in; no Azure resources are created by committing this code.

## Architecture

- Frontend: React + Vite, served by Nginx in containers.
- API: FastAPI, SQLAlchemy, PostgreSQL.
- CI/CD: TeamCity Kotlin DSL, build/test/containerize, environment promotion and approval gates.
- Infrastructure: Terraform root configurations per environment and reusable child modules.
- Secrets: Azure Key Vault / TeamCity secure parameters. Never commit credentials, state files, or real `terraform.tfvars`.

## Environments and deployment modes

Each environment has its own Terraform root under `terraform/environments/{dev,qa,prod}`. Set `deployment_mode` to `vm`, `paas`, or `aks`. Only the selected mode is provisioned. Review `terraform plan` and estimated Azure cost before applying. AKS and managed databases can incur ongoing charges.

## Quick start (local application)

1. Copy `.env.example` to `.env` and set local-only values.
2. Run `docker compose up --build`.
3. Frontend: http://localhost:8080; API docs: http://localhost:8000/docs; health: http://localhost:8000/health.

## Terraform

Use Terraform 1.6+ and Azure CLI authentication (`az login`). Configure the remote state backend separately for each environment before `terraform init`; backend storage must already exist. Start with `terraform/environments/dev` and its `terraform.tfvars.example`. Never put secrets in tfvars committed to Git.

## TeamCity

Configure a TeamCity project connected to this repository and enable Kotlin DSL versioned settings from `.teamcity`. Add repository, Azure workload identity/service principal, registry, and Key Vault values as secure parameters. Configure manual approval for QA and production promotion in TeamCity. See `docs/TEAMCITY.md`.

## Security and operations

See `docs/SECURITY.md`, `docs/OPERATIONS.md`, and `docs/ARCHITECTURE.md`. Database endpoints are private in the VM design; production should use managed identity/workload identity where supported, private networking, TLS, backups, and least-privilege RBAC.

## License

Internal learning/reference project. Add an organizational license before external redistribution.
