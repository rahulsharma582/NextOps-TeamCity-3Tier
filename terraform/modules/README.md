# Reusable Azure modules

The three independent environment roots (`dev`, `qa`, `prod`) wire the shared infrastructure and optional deployment modules. Each root has its own AzureRM provider configuration and environment-specific `terraform.tfvars.example`.

| Module | Instantiated by roots | Design |
|---|---|---|
| `resource-group` | Always | Environment resource group |
| `network` | Always | VNet and `for_each` subnet map; optional subnet delegation |
| `monitoring` | Always | Log Analytics workspace |
| `acr` | When `deployment_target` is not `none` | Basic ACR, admin account disabled |
| `postgres-flexible` | When `enable_data_services=true` | Private Flexible Server, delegated subnet and private DNS |
| `key-vault` | When `enable_data_services=true` | RBAC, public access disabled, private endpoint and private DNS |
| `linux-vm` | `deployment_target=vm` | Private Ubuntu VM, SSH key only, inbound SSH restricted to the Octopus worker CIDR, Docker/Compose bootstrap, outbound NAT |
| `app-service` | `deployment_target=appservice` | Frontend and backend Linux Web Apps, backend private endpoint/DNS, managed identity ACR pull, VNet integration |
| `aks` | `deployment_target=aks` | Managed identity, Azure RBAC, OIDC/workload identity, Azure CNI overlay, Log Analytics |

## Environment selection

Set exactly one compute target per environment:

- `none`: only resource group, VNet/subnets and Log Analytics are created.
- `vm`: creates ACR, a private VM and NAT Gateway egress. VM has no public IP and no inbound NSG rules; a NAT Gateway provides outbound package/registry access and the Octopus worker must reach it over the private network. The VM stack includes its own PostgreSQL container.
- `appservice`: requires `enable_data_services=true`; creates ACR, private PostgreSQL, private Key Vault and two VNet-integrated Web Apps.
- `aks`: requires `enable_data_services=true` and `aks_deployer_object_id`; creates ACR, private PostgreSQL, private Key Vault and a private AKS API endpoint. The Octopus Azure service principal receives Cluster User and AKS RBAC Admin roles.

The example tfvars deliberately set `deployment_target = "none"` and `enable_data_services = false` to avoid creating billable compute/database services by default. Set globally unique ACR, PostgreSQL and Key Vault names and supply passwords/SSH public keys through secure Terraform variables only after approving cost and network design.

## Network requirements

The subnet map includes:
- `app` for VM or AKS nodes.
- `postgres` delegated to `Microsoft.DBforPostgreSQL/flexibleServers`.
- `private-endpoints` for private endpoint NICs.
- `appservice` delegated to `Microsoft.Web/serverFarms` for regional App Service VNet integration.

The PostgreSQL private DNS zone is linked to the environment VNet. Key Vault uses `privatelink.vaultcore.azure.net` with a private endpoint and VNet link. ACR is Basic with public registry access and admin authentication disabled; the TeamCity service principal receives `AcrPush`; the VM's Octopus pull service principal receives `AcrPull`; App Service and AKS managed identities receive `AcrPull`. Set `teamcity_acr_pusher_object_id` for every compute target and `vm_acr_puller_object_id` for VM mode. App Service also requires `appservice_deployer_object_id` (Website Contributor); private AKS requires `aks_deployer_object_id` (Cluster User and AKS RBAC Admin) for the Octopus Azure service principal.

## State and secrets

Configure a separate remote state backend/key for each environment before plan/apply. Supply `ARM_SUBSCRIPTION_ID` and Azure CLI/workload identity authentication to the runner. Sensitive PostgreSQL passwords and the App Service connection string are Terraform sensitive values, but still enter Terraform state: secure the backend with encryption, RBAC and state access controls. The Key Vault module provisions the private vault baseline but does not automatically seed application secrets; use an authorized secret-provisioning step and Key Vault references before production. Never commit real tfvars, database URLs, passwords, private SSH keys, subscription IDs or credentials.

No Azure resources are created by GitHub commits. Review the plan and cost before any apply.