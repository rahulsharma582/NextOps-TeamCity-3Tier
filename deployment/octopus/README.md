# Octopus Deploy release orchestration

## Responsibility split

- **TeamCity = CI**: checkout, test, scan, build frontend/backend images, push immutable image tags/digests to Azure Container Registry (ACR), and publish a small release manifest as a build artifact.
- **Octopus Deploy = CD**: create a release from the TeamCity build, deploy the same image versions to Dev, QA and Prod, apply environment-specific configuration, and enforce approvals/lifecycles.
- **Terraform = infrastructure**: provision Azure resources independently. Do not run Terraform apply automatically from an application deployment step.

## Octopus project model

Create an Octopus project named `NextOps-3Tier` and add these environments:

1. `Dev`
2. `QA`
3. `Prod`

Create a lifecycle with phases Dev -> QA -> Prod. Configure QA and Prod phase approvals in the Octopus UI; require an authorized approver for each phase. Restrict Prod deployment permissions. Do not rely only on a TeamCity build parameter for production approval.

Create a deployment process with these steps:

1. **Acquire release manifest** — consume the TeamCity artifact containing `release-manifest.json`.
2. **Validate release** — fail unless both image references are fully qualified ACR references and use an immutable build tag or digest.
3. **Deploy application** — select exactly one target type per Octopus project variable `Deploy.Target`: `vm`, `appservice`, or `aks`.
4. **Smoke test** — call `/health` and `/ready` on the deployed API and fail the deployment on a non-2xx response.

Use Octopus variable sets scoped by environment for non-secret values. Store passwords, tokens and connection strings as sensitive variables or retrieve them from Azure Key Vault using an Octopus-supported Azure account/integration. Never place secrets in Git, TeamCity build logs, command-line arguments or release notes.

## Required project variables

| Variable | Example / purpose |
|---|---|
| `Deploy.Target` | `vm`, `appservice`, or `aks` |
| `Azure.ResourceGroup` | Environment resource group |
| `Azure.Location` | `Central India` |
| `Acr.LoginServer` | ACR login server |
| `Images.Frontend` | Full immutable frontend image reference |
| `Images.Backend` | Full immutable backend image reference |
| `VM.Host` | VM private DNS/IP reachable by Octopus worker |
| `AppService.FrontendName` | Frontend Web App name |
| `AppService.BackendName` | Backend Web App name |
| `AKS.ClusterName` | AKS cluster name |
| `AKS.Namespace` | Usually `nextops` |

## TeamCity -> Octopus handoff

TeamCity should call the Octopus CLI after successful image publication:

- Push the release manifest/package to the Octopus built-in feed.
- Create a release for `NextOps-3Tier` using the TeamCity build number as release version.
- Deploy to `Dev` first.
- Let the Octopus lifecycle control progression to QA and Prod.

Keep the Octopus API key in TeamCity secure parameters (for example `env.OCTOPUS_API_KEY`) and the server URL in a normal parameter. Do not echo either value. Use a dedicated Octopus service account with least privilege.

## Worker connectivity

Use an Octopus worker that can reach the target private network. For VM deployments, prefer a worker in the VNet and SSH/WinRM with a dedicated deployment identity. For AKS, use an Azure service connection and short-lived cluster credentials. For App Service, use Azure Resource Manager authentication. Avoid exposing SSH, Kubernetes API or database ports publicly.

## Important

This repository contains the deployment handoff contract and starter scripts, not an already-connected Octopus instance. The Octopus project, environments, lifecycle, Azure account, worker pool, variable scopes and approvals must be configured in your Octopus server. No Azure or Octopus deployment is triggered by committing these files.
