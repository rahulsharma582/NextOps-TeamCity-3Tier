# Architecture

React frontend → FastAPI backend → PostgreSQL.

## Delivery ownership

- GitHub is the source repository.
- TeamCity owns CI: tests, frontend build, Terraform validation, Trivy scans, container build, ACR push and Octopus release handoff.
- Octopus Deploy owns CD: deploy the same immutable image references to Dev, promote to QA and Prod, apply environment-scoped variables, gate approvals and retain deployment history.
- Terraform owns Azure infrastructure and is run separately from application releases. Octopus deployment steps must not invoke Terraform apply.

## Runtime targets

Each environment root supports one selected compute target:

- `vm`: private Ubuntu VM, Docker Compose frontend/backend/PostgreSQL (do not enable the separate managed data services in VM mode), dedicated Octopus pull service principal for ACR access and NAT Gateway for outbound access. Octopus worker reaches the VM over private networking.
- `appservice`: separate Linux Web Apps for frontend and backend, managed identity ACR pull, regional VNet integration, a private backend Web App endpoint and private PostgreSQL Flexible Server.
- `aks`: private AKS API endpoint, Azure RBAC/workload identity, ACR pull via kubelet identity, Kubernetes Deployments/Services/HPA and private PostgreSQL Flexible Server.

The `none` target creates only the resource group, VNet/subnets and Log Analytics foundation. Environment examples default to `none` and disable data services so billable compute/database services are not created accidentally.

## Network and data

Each environment uses a dedicated VNet and subnets for application nodes, delegated PostgreSQL, private endpoints and delegated App Service integration. PostgreSQL Flexible Server is private-only with a VNet-linked private DNS zone. Key Vault uses RBAC and a private endpoint. ACR uses a Basic registry with admin authentication disabled; TeamCity receives `AcrPush` and runtime identities receive `AcrPull`.

Do not provision VM, App Service and AKS together unless the extra cost and operations burden are explicitly accepted. Review Terraform plans, state security, DNS, worker connectivity, ingress/TLS and database credentials before production use.