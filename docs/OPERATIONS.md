# Operations

## Local
Copy .env.example to .env, replace the local password, then run docker compose up --build. Use docker compose down to stop; docker compose down -v permanently deletes the local database volume.

## Azure
Authenticate with az login, select the intended subscription, configure a unique remote-state backend per environment, run terraform init, terraform plan and inspect proposed resources before apply. Production changes require approval and a rollback plan.

## Cost and cleanup
AKS, VMs, managed PostgreSQL, NAT Gateway, Log Analytics ingestion and public IPs can incur ongoing charges. Start with one mode in dev. Back up databases before destructive cleanup.
