# Security baseline

Never commit .env, real terraform.tfvars, credentials, private keys, database URLs or Terraform state. Use TeamCity secure parameters and Octopus sensitive variables; prefer managed identities and workload identity federation over long-lived client secrets.

## Identity and registry

- TeamCity ACR push service principal: grant only ACR `AcrPush` using `teamcity_acr_pusher_object_id`; keep its client secret in TeamCity secure parameters.
- VM deployment pull service principal: grant ACR `AcrPull` using `vm_acr_puller_object_id`; store its secret in Octopus sensitive variables and log out immediately after image pull.
- App Service and AKS managed identities: grant ACR `AcrPull`.
- Octopus App Service deployment identity: `Website Contributor` on the two Web Apps.
- Octopus AKS deployment identity: Cluster User plus AKS RBAC Admin on the private cluster.
- Keep SSH private keys on the Octopus worker; use strict host-key checking. Do not create public SSH ingress rules.

## Network and secrets

PostgreSQL Flexible Server is private-only on a delegated subnet with private DNS. Key Vault has public access disabled and uses a private endpoint/RBAC. App Service uses one shared Linux plan, regional VNet integration and a private backend endpoint; AKS has a private API endpoint; VM has no public IP, permits SSH only from the configured private Octopus worker CIDR, and uses NAT Gateway only for outbound traffic; ACR pull uses a short-lived Docker login with the scoped Octopus service principal. Octopus workers must have private network connectivity to VM/AKS targets.

Sensitive PostgreSQL passwords passed to Terraform still enter Terraform state. Protect the remote state backend with encryption, RBAC and restricted access. The App Service connection string is configured as an app setting from a sensitive Terraform input; use a dedicated least-privilege application DB login and Key Vault references for production. For AKS, inject DATABASE_URL through Octopus sensitive variables or a managed secret integration, never a committed literal.

Enable HTTPS, TLS to PostgreSQL, image/dependency scanning, backups and audit logs. Review Terraform plans, role assignments, private DNS, ingress/TLS and costs before production apply.
