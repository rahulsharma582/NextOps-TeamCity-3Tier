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

1. **Checkout, deploy and smoke test** — use one Run a Script step so the checkout directory remains available to the deployment script. Map the Octopus variables to the environment variables listed below, then run:
   ```bash
   set -euo pipefail
   : "${GIT_COMMIT:?Map Octopus variable Git.Commit to GIT_COMMIT}"
   workdir="$(mktemp -d)"
   trap 'rm -rf "$workdir"' EXIT
   git clone --filter=blob:none --no-checkout https://github.com/rahulsharma582/NextOps-TeamCity-3Tier.git "$workdir"
   git -C "$workdir" fetch --depth 1 origin "$GIT_COMMIT"
   git -C "$workdir" checkout --detach "$GIT_COMMIT"
   cd "$workdir"
   bash deployment/octopus/scripts/deploy-target.sh
   ```
   The dispatcher selects `deploy-vm.sh`, `deploy-appservice.sh`, or `deploy-aks.sh` using `DEPLOY_TARGET`, then runs `smoke-test.sh`. The step fails on unsupported targets or failed health checks.
The TeamCity pipeline builds/pushes images and creates a release with the image references and exact Git.Commit SHA as prompted variables. `release-manifest.json` is also published as a build artifact for traceability; it is not currently uploaded as an Octopus package.

Use Octopus variable sets scoped by environment for non-secret values. Store passwords, tokens and connection strings as sensitive variables or retrieve them from Azure Key Vault using an Octopus-supported Azure account/integration. Never place secrets in Git, TeamCity build logs, command-line arguments or release notes.

## Required project variables

| Octopus variable | Script environment variable | Purpose |
|---|---|---|
| `Deploy.Target` | `DEPLOY_TARGET` | `vm`, `appservice`, or `aks` |
| `Acr.LoginServer` | `ACR_LOGIN_SERVER` | ACR login server |
| `Acr.PullUsername` | `ACR_PULL_USERNAME` | VM-only pull service principal client ID |
| `Acr.PullPassword` | `ACR_PULL_PASSWORD` | VM-only pull service principal secret; sensitive |
| `Images.Frontend` | `FRONTEND_IMAGE` | Full immutable frontend image reference |
| `Images.Backend` | `BACKEND_IMAGE` | Full immutable backend image reference |
| `Git.Commit` | `GIT_COMMIT` | Exact source commit SHA for this release |
| `Azure.ResourceGroup` | `AZURE_RESOURCE_GROUP` / `AKS_RESOURCE_GROUP` | Target environment resource group |
| `VM.Host` | `VM_HOST` | VM private DNS/IP reachable by Octopus worker |\n| `VM.WorkerSubnetCidr` | Terraform `octopus_worker_subnet_cidr` | Private Octopus worker CIDR allowed through VM NSG on TCP/22 |
| `VM.User` | `VM_USER` | SSH user; defaults to `azureuser` |
| `VM.PostgresPassword` | `POSTGRES_PASSWORD` | Sensitive local PostgreSQL password for VM Compose |
| `AppService.FrontendName` | `FRONTEND_APP_NAME` | Frontend Web App name |
| `AppService.BackendName` | `BACKEND_APP_NAME` | Backend Web App name |
| `AKS.ClusterName` | `AKS_CLUSTER_NAME` | Private AKS cluster name |
| `Database.Url` | `DATABASE_URL` | Sensitive PostgreSQL URL for AKS deployment |
| `Application.BaseUrl` | `API_BASE_URL` | Deployed frontend/API base URL used for smoke tests |

Map each Octopus variable to the corresponding script environment variable in the Run a Script step. Mark password and database URL values sensitive.
## TeamCity -> Octopus handoff

TeamCity should call the Octopus CLI after successful image publication:

- Publish the `artifacts/release-manifest.json` TeamCity artifact for traceability.
- Create a release for `NextOps-3Tier` using the TeamCity build number as release version.
- Pass `Images.Frontend`, `Images.Backend` and `Git.Commit` as prompted variables and deploy to `Dev` first.
- Let the Octopus lifecycle control progression to QA and Prod.

Keep the Octopus API key in TeamCity secure parameters (for example `env.OCTOPUS_API_KEY`) and the server URL in a normal parameter. Do not echo either value. Use a dedicated Octopus service account with least privilege.

## Worker connectivity

Use an Octopus worker with Git, Bash, SSH/SCP, Python 3, curl and (for App Service/AKS) Azure CLI; AKS deployment also requires kubectl. The worker must reach the target private network where applicable. For VM deployments, the worker must reach the VM private IP over the VNet/peering/VPN and have its host key preloaded; SSH uses a dedicated deployment identity. The VM deployment logs in to ACR with a dedicated pull-only service principal whose object ID is set as `vm_acr_puller_object_id`; its credentials are stored as sensitive Octopus variables and the Docker login is removed after the pull. For AKS, the cluster API endpoint is private: use an Octopus worker in the VNet or connected network, authenticate with the Azure service principal whose object ID is set as `aks_deployer_object_id`, and use short-lived cluster credentials. For App Service, use Azure Resource Manager authentication; set the service principal object ID as `appservice_deployer_object_id` so Terraform grants Website Contributor on both Web Apps. Avoid exposing SSH, Kubernetes API or database ports publicly.

## Important

Create the deployment process steps in Octopus and map the project variables to the script environment variables (including `DEPLOY_TARGET`, `FRONTEND_IMAGE`, `BACKEND_IMAGE`, `ACR_LOGIN_SERVER`, `ACR_PULL_USERNAME`, `ACR_PULL_PASSWORD`, `VM_HOST`, `VM_USER`, `POSTGRES_PASSWORD` for VM, `AKS_RESOURCE_GROUP`, `AKS_CLUSTER_NAME`, `AZURE_RESOURCE_GROUP`, `FRONTEND_APP_NAME`, `BACKEND_APP_NAME`, `DATABASE_URL` for AKS, and `API_BASE_URL`). Mark `DATABASE_URL` and credentials sensitive. For AKS, apply `namespace.yaml`, `backend.yaml`, `frontend.yaml` and `hpa.yaml` through the provided script; configure an ingress controller and TLS secret separately. For VM, the deployment script uploads the Compose file and creates protected `.env`, `db.env` and `backend.env` files from the sensitive `POSTGRES_PASSWORD` variable. The VM must be reachable over its private IP from the Octopus worker; the VM's Octopus pull service principal needs `AcrPull`. For App Service, grant the Web Apps' managed identities ACR pull permissions and configure app settings/database connectivity.

This repository does not connect to your Octopus instance automatically. The Octopus project, environments, lifecycle, Azure account, worker pool, variable scopes, deployment process steps and approvals must be configured in your Octopus server. No Azure or Octopus deployment is triggered by committing these files.
