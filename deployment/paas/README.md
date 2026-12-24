# Azure App Service deployment target

The Terraform environment roots now support `deployment_target = "appservice"` with `enable_data_services = true`. This provisions:

- A Basic Azure Container Registry with admin credentials disabled.
- A private PostgreSQL Flexible Server on a delegated subnet and private DNS zone.
- A private RBAC-enabled Key Vault with a private endpoint.
- Separate Linux Web Apps for frontend (Nginx) and backend (FastAPI), each with a system-assigned identity and ACR pull role.
- Regional VNet integration for both Web Apps so the backend can reach private PostgreSQL and the frontend can reach the backend private endpoint.
- A private endpoint and `privatelink.azurewebsites.net` DNS link for the backend Web App; only the frontend remains publicly reachable over HTTPS.

Set globally unique `acr_name`, `postgres_server_name`, `key_vault_name` and `app_service_name_prefix` values in the environment tfvars. Supply `postgres_admin_password`, `teamcity_acr_pusher_object_id` and `appservice_deployer_object_id` through secure Terraform variables. The Terraform state contains the database connection string because it is configured as an App Service setting; secure the remote state and replace the admin DB login with a dedicated least-privilege application login before production use.

Octopus Deploy updates the frontend/backend image references using the deployment scripts. Set environment-scoped `AZURE_RESOURCE_GROUP`, `FRONTEND_APP_NAME`, `BACKEND_APP_NAME`, `FRONTEND_IMAGE`, `BACKEND_IMAGE` and `API_BASE_URL` variables. The frontend Nginx image reads `BACKEND_URL` at runtime and proxies same-origin API requests to the backend Web App.

The App Service deployment process and Azure service principal must be configured in Octopus. No App Service or database resources are created by a GitHub commit; select the target and review the Terraform plan before applying.
