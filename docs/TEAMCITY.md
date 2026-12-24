# TeamCity CI setup

## TeamCity is CI; Octopus is CD

TeamCity builds and tests the application, scans it, builds immutable frontend/backend container images, pushes them to ACR, and publishes `release-manifest.json` as a build artifact. It must not deploy directly to QA or Prod.

Octopus Deploy owns release creation, environment promotion, deployment execution, approvals and deployment history. See [deployment/octopus/README.md](../deployment/octopus/README.md).

## Agent prerequisites

Install Git, Python 3.12, Node 22, Terraform 1.6+, Docker Engine/Buildx, Trivy, Azure CLI, Octopus CLI and (for relevant checks) kubectl/Helm, jq and curl. Create a dedicated ACR push service principal, set its object ID as `teamcity_acr_pusher_object_id` in the selected Terraform environment, and store its client ID/secret as `env.ACR_USERNAME` and secure `env.ACR_PASSWORD`. The root grants it `AcrPush`. Never commit the secret.

## Secure TeamCity parameters

- `env.ACR_LOGIN_SERVER` — ACR login server (non-secret).
- `env.ACR_USERNAME` — ACR push service principal client ID (non-secret).
- `env.ACR_PASSWORD` — ACR push service principal client secret (secure parameter).
- `env.IMAGE_TAG` — unique release tag; the Kotlin DSL defaults to `1.0.<build-counter>`.
- Azure identity — optional for diagnostics/plan operations; Terraform validate does not create Azure resources. ACR image push uses the dedicated service principal above.
- `env.OCTOPUS_URL`, `env.OCTOPUS_API_KEY`, `env.OCTOPUS_SPACE`, `env.OCTOPUS_PROJECT` — only if enabling automatic Octopus release creation; API key must be a password/secure parameter.

Never echo secure parameters. Use least-privilege ACR push and Octopus permissions.

## Build sequence

1. Backend tests (`pytest`).
2. Frontend production build (`npm run build`).
3. Terraform formatting and validation for each environment root.
4. Trivy filesystem, secret, Terraform misconfiguration and built-container image vulnerability scans.
5. Container build/push using a scoped ACR push service principal; record immutable registry digests in the manifest and validate with `validate-release.sh`.
6. Publish `artifacts/release-manifest.json` as a TeamCity artifact.
7. Create an Octopus release using that exact build/tag and Git commit SHA. Deploy to Dev; Octopus lifecycle controls QA and Prod.

The Kotlin DSL runs backend tests, frontend build, Terraform formatting/validation and Trivy scans, then (when configured) builds/pushes digest-pinned images and invokes the Octopus CLI to create a release and deploy Dev. Configure `ACR_LOGIN_SERVER`, `ACR_USERNAME`, secure `ACR_PASSWORD`, an immutable SemVer `IMAGE_TAG` (the DSL defaults to `1.0.<build-counter>`), `OCTOPUS_URL`, secure `OCTOPUS_API_KEY` and `OCTOPUS_SPACE` in TeamCity. The Octopus project deployment process must define prompted variables `Images.Frontend`, `Images.Backend` and `Git.Commit` and perform the target-specific deployment. QA and Prod promotions remain controlled by the Octopus lifecycle and approvals.
