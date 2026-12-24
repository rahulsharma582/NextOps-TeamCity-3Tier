# TeamCity CI setup

## TeamCity is CI; Octopus is CD

TeamCity builds and tests the application, scans it, builds immutable frontend/backend container images, pushes them to ACR, and publishes `release-manifest.json` as a build artifact. It must not deploy directly to QA or Prod.

Octopus Deploy owns release creation, environment promotion, deployment execution, approvals and deployment history. See [deployment/octopus/README.md](../deployment/octopus/README.md).

## Agent prerequisites

Install Git, Python 3.12, Node 22, Terraform 1.6+, Docker Engine/Buildx, Azure CLI and (for relevant checks) kubectl/Helm, jq and curl. Configure a TeamCity agent identity that can push only to the target ACR repositories. Prefer Azure workload identity/service principal federation where supported; do not store client secrets in source control.

## Secure TeamCity parameters

- `env.ACR_LOGIN_SERVER` — ACR login server (non-secret).
- `env.IMAGE_TAG` — unique immutable tag, normally the TeamCity build number plus commit SHA.
- Azure identity — configure using the agent's managed identity or federated service connection.
- `env.OCTOPUS_URL`, `env.OCTOPUS_API_KEY`, `env.OCTOPUS_SPACE`, `env.OCTOPUS_PROJECT` — only if enabling automatic Octopus release creation; API key must be a password/secure parameter.

Never echo secure parameters. Use least-privilege ACR push and Octopus permissions.

## Build sequence

1. Backend tests (`pytest`).
2. Frontend production build (`npm run build`).
3. Terraform format and validation for each environment root.
4. Container build and push using `deployment/octopus/scripts/build-and-push-images.sh`.
5. Publish `artifacts/release-manifest.json` as a TeamCity artifact.
6. Create an Octopus release using that exact build/tag. Deploy to Dev; Octopus lifecycle controls QA and Prod.

The initial Kotlin DSL in `.teamcity/settings.kts` is a validation-only build. The build/push script and Octopus handoff contract are committed, but automatic TeamCity-to-Octopus release creation still requires configuring the Octopus CLI, feed/package or build-information integration, project process and secure parameters in the TeamCity server.
