# Reusable Azure modules

These child modules are building blocks; they are not all instantiated by the current environment roots yet.

| Module | Purpose | Important inputs / notes |
|---|---|---|
| `resource-group` | Resource group | name, location, tags |
| `network` | VNet and subnets using `for_each` | address space and subnet map |
| `monitoring` | Log Analytics workspace | workspace name and retention |
| `acr` | Azure Container Registry | use managed identity/RBAC; admin user disabled by default |
| `key-vault` | RBAC-enabled Key Vault | public access disabled; create a private endpoint and DNS integration before use |
| `postgres-flexible` | PostgreSQL Flexible Server | requires delegated subnet and private DNS zone IDs; public access disabled; password is sensitive |
| `linux-vm` | Ubuntu VM with SSH key only | private NIC, no public IP, NSG initially has no inbound rules |
| `app-service` | Linux Web App for Containers | HTTPS-only and system-assigned identity |
| `aks` | AKS cluster | managed identity, Azure RBAC, OIDC/workload identity and Log Analytics |

## Deployment design

Keep the root modules for dev, qa and prod independent. Use environment-specific tfvars and remote state keys. Instantiate only the compute target selected for that environment; do not create VM, App Service and AKS together unless that is explicitly required and budgeted.

The PostgreSQL module expects a subnet already delegated to `Microsoft.DBforPostgreSQL/flexibleServers` and a private DNS zone ending in `postgres.database.azure.com`. Link that zone to the VNet. Do not pass a general-purpose application subnet.

The Key Vault module disables public network access. It is intentionally not reachable until its private endpoint, private DNS zone and VNet link are provisioned. Grant access through Azure RBAC, not access policies.

No secrets, SSH private keys, subscription IDs or credentials belong in tfvars or Git. Supply sensitive values from the CI/CD secret store at plan/apply time.
