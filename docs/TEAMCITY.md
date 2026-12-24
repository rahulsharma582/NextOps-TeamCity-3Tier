# TeamCity setup

1. Create a TeamCity project connected to this repository and enable Kotlin DSL versioned settings at .teamcity.
2. Install Git, Python 3.12, Node 22, Terraform 1.6+, Docker Buildx, Azure CLI and kubectl/Helm on agents as needed.
3. Add Azure workload identity/service connection, registry and Key Vault values as secure parameters. Never commit credentials.
4. Add separate image build/publish and deployment configurations for dev, QA and prod. Require manual approval before QA and a distinct production approval; restrict approvers.
5. Promote the exact image digest produced by CI; do not rebuild per environment.

The initial DSL runs backend tests, frontend build and Terraform formatting. Environment deployments, artifact promotion and approval gates still need TeamCity configuration after Azure identities and registry exist.
