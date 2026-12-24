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

1. **Checkout release source** — add a Run a Script step that checks out the exact `Git.Commit` passed by TeamCity. For this public repository, the step can use:
   ```bash
   set -euo pipefail
   : "${GIT_COMMIT:?Map Octopus variable Git.Commit to GIT_COMMIT}"
   workdir="$(mktemp -d)"
   git clone --filter=blob:none --no-checkout https://github.com/rahulsharma582/NextOps-TeamCity-3Tier.git "$workdir"
   git -C "$workdir" fetch --depth 1 origin "$GIT_COMMIT"
   git -C "$workdir" checkout --detach "$GIT_COMMIT"
   cd "$workdir"
   ```
2. **Deploy application and smoke test** — map the Octopus variables to the environment variables listed below, then run `bash deployment/octopus/scripts/deploy-target.sh`. The dispatcher selects `deploy-vm.sh`, `deploy-appservice.sh`, or `deploy-aks.sh` using `DEPLOY_TARGET`, then runs `smoke-test.sh`. The step fails on unsupported targets or failed health checks.

The TeamCity pipeline builds/pushes images and creates a release with the image references and exact Git.Commit SHA as prompted variables. `release-manifest.json` is also published as a build artifact for traceability; it is not currently uploaded as an Octopus package.

Use Octopus variable sets scoped by environment for non-secret values. Store passwords, tokens and connection strings as sensitive variables or retrieve them from Azure Key Vault using an Octopus-supported Azure account/integration. Never place secrets in Git, TeamCity build logs, command-line arguments or release notes.

## Required project variables

| Variable | Example / purpose |
|---|---|
| `Deploy.Target` / `DEPLOY_TARGET` | `vm`, `appservice`, or `aks` |
| `Azure.ResourceGroup` | Environment resource group |
| `Azure.Location` | `Central India` |
| `Acr.LoginServer` | ACR login server |
| `Images.Frontend` / `FRONTEND_IMAGE` | Full immutable frontend image reference |
| `Images.Backend` / `BACKEND_IMAGE` | Full immutable backend image reference |
| `Git.Commit` / `GIT_COMMIT` | Exact source commit SHA for this release |
| `VM.Host` | VM private DNS/IP reachable by Octopus worker |
| `AppService.FrontendName` | Frontend Web App name |
| `AppService.BackendName` | Backend Web App name |
| `AKS.ClusterName` | AKS cluster name |
| `AKS.Namespace` | Usually `nextops` |

## TeamCity -> Octopus handoff

TeamCity should call the Octopus CLI after successful image publication:

- Publish the `artifacts/release-manifest.json` TeamCity artifact for traceability.
- Create a release for `NextOps-3Tier` using the TeamCity build number as release version.
- Pass `Images.Frontend` and `Images.Backend` as prompted variables and deploy to `Dev` first.
- Let the Octopus lifecycle control progression to QA and Prod.

Keep the Octopus API key in TeamCity secure parameters (for example `env.OCTOPUS_API_KEY`) and the server URL in a normal parameter. Do not echo either value. Use a dedicated Octopus service account with least privilege.

## Worker connectivity

Use an Octopus worker that can reach the target private network. For VM deployments, the worker must reach the VM private IP over the VNet/peering/VPN and have its host key preloaded; SSH uses a dedicated deployment identity. The VM's system-assigned identity pulls from ACR. For AKS, the cluster API endpoint is private: use an Octopus worker in the VNet or connected network, authenticate with the Azure service principal whose object ID is set as `aks_deployer_object_id`, and use short-lived cluster credentials. For App Service, use Azure Resource Manager authentication; set the service principal object ID as `appservice_deployer_object_id` so Terraform grants Website Contributor on both Web Apps. Avoid exposing SSH, Kubernetes API or database ports publicly.

## Important

Create the deployment process steps in Octopus and map the project variables to the script environment variables (including `DEPLOY_TARGET`, `FRONTEND_IMAGE`, `BACKEND_IMAGE`, `ACR_LOGIN_SERVER`, `VM_HOST`, `VM_USER`, `POSTGRES_PASSWORD` for VM, `AKS_RESOURCE_GROUP`, `AKS_CLUSTER_NAME`, `AZURE_RESOURCE_GROUP`, `FRONTEND_APP_NAME`, `BACKEND_APP_NAME`, `DATABASE_URL` for AKS, and `API_BASE_URL`). Mark `DATABASE_URL` and credentials sensitive. For AKS, apply `namespace.yaml`, `backend.yaml`, `frontend.yaml` and `hpa.yaml` through the provided script; configure an ingress controller and TLS secret separately. For VM, the deployment script uploads the compose file and creates a protected `.env` from the sensitive `POSTGRES_PASSWORD` variable. The VM must be reachable over its private IP from the Octopus worker; its system-assigned identity needs `AcrPull`. For App Service, grant the Web Apps' managed identities ACR pull permissions and configure app settings/database connectivity.

This repository does not connect to your Octopus instance automatically. The Octopus project, environments, lifecycle, Azure account, worker pool, variable scopes, deployment process steps and approvals must be configured in your Octopus server. No Azure or Octopus deployment is triggered by committing these files.
