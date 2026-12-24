# Architecture

React frontend → FastAPI backend → PostgreSQL. TeamCity validates code, tests, builds immutable images and promotes the same artifacts through dev, QA and production. Terraform uses reusable child modules and environment-specific root modules.

VM mode uses Linux hosts and Docker Compose; PaaS mode uses App Service and managed PostgreSQL; AKS mode uses Kubernetes Deployments/Services/HPA with external managed PostgreSQL. Do not provision all modes at once without accepting the additional cost.
