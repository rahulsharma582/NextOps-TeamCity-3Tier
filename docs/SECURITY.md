# Security baseline

Never commit .env, real terraform.tfvars, credentials, private keys or Terraform state. Use TeamCity secure parameters and Azure Key Vault; prefer workload identity federation over long-lived secrets. Enable HTTPS, TLS to PostgreSQL, private endpoints/VNet integration and restricted NSGs for production. Use managed identities, least-privilege RBAC, image/dependency scanning, backups and audit logs. Kubernetes DATABASE_URL must be injected from Key Vault/CSI or controlled secret management, never a committed literal.
