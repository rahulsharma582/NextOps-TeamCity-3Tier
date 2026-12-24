import jetbrains.buildServer.configs.kotlin.*
import jetbrains.buildServer.configs.kotlin.buildSteps.script
import jetbrains.buildServer.configs.kotlin.triggers.vcs

version = "2024.12"

project {
    buildType(ValidateAndTest)
}

object ValidateAndTest : BuildType({
    name = "01 - Validate, Build and Octopus Dev Release"
    buildNumberPattern = "1.0.%build.counter%"
    artifactRules = "artifacts/**"

    vcs {
        root(DslContext.settingsRoot)
    }

    steps {
        script {
            name = "Backend tests and deployment script syntax"
            scriptContent = """
                set -euo pipefail
                for script in deployment/octopus/scripts/*.sh; do
                  bash -n "${'$'}script"
                done
                python -m pip install -r applications/backend/requirements.txt
                python -m pytest -q applications/backend/tests
            """.trimIndent()
        }

        script {
            name = "Frontend build"
            scriptContent = """
                set -euo pipefail
                cd applications/frontend
                npm install
                npm run build
            """.trimIndent()
        }

        script {
            name = "Terraform fmt and validate"
            scriptContent = """
                set -euo pipefail
                terraform fmt -recursive terraform
                for env in dev qa prod; do
                  terraform -chdir="terraform/environments/${'$'}env" init -backend=false -input=false
                  terraform -chdir="terraform/environments/${'$'}env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Trivy filesystem and IaC security scan"
            scriptContent = """
                set -euo pipefail
                command -v trivy >/dev/null || { echo "Trivy is required on the TeamCity agent"; exit 1; }
                trivy fs --scanners vuln,secret,misconfig --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 .
                trivy config --severity HIGH,CRITICAL --exit-code 1 terraform
            """.trimIndent()
        }

        script {
            name = "Build images and create Octopus Dev release"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${'
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER, IMAGE_TAG, ACR_USERNAME and secure ACR_PASSWORD."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                bash deployment/octopus/scripts/validate-release.sh artifacts/release-manifest.json
                if [[ -n "${'$'}{OCTOPUS_URL:-}" && -n "${'$'}{OCTOPUS_SPACE:-}" && -n "${'$'}{OCTOPUS_API_KEY:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_SPACE and secure OCTOPUS_API_KEY."
                fi
            """.trimIndent()
        }
    }

    triggers {
        vcs { }
    }

    params {
        param("env.IMAGE_TAG", "%build.number%")
    }
})
}{ACR_LOGIN_SERVER:-}" || -z "${'
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                bash deployment/octopus/scripts/validate-release.sh artifacts/release-manifest.json
                if [[ -n "${'$'}{OCTOPUS_URL:-}" && -n "${'$'}{OCTOPUS_SPACE:-}" && -n "${'$'}{OCTOPUS_API_KEY:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_SPACE and secure OCTOPUS_API_KEY."
                fi
            """.trimIndent()
        }
    }

    triggers {
        vcs { }
    }

    params {
        param("env.IMAGE_TAG", "%build.number%")
    }
})
}{ACR_USERNAME:-}" || -z "${'
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                bash deployment/octopus/scripts/validate-release.sh artifacts/release-manifest.json
                if [[ -n "${'$'}{OCTOPUS_URL:-}" && -n "${'$'}{OCTOPUS_SPACE:-}" && -n "${'$'}{OCTOPUS_API_KEY:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_SPACE and secure OCTOPUS_API_KEY."
                fi
            """.trimIndent()
        }
    }

    triggers {
        vcs { }
    }

    params {
        param("env.IMAGE_TAG", "%build.number%")
    }
})
}{ACR_PASSWORD:-}" || -z "${'
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                bash deployment/octopus/scripts/validate-release.sh artifacts/release-manifest.json
                if [[ -n "${'$'}{OCTOPUS_URL:-}" && -n "${'$'}{OCTOPUS_SPACE:-}" && -n "${'$'}{OCTOPUS_API_KEY:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_SPACE and secure OCTOPUS_API_KEY."
                fi
            """.trimIndent()
        }
    }

    triggers {
        vcs { }
    }

    params {
        param("env.IMAGE_TAG", "%build.number%")
    }
})
}{IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                bash deployment/octopus/scripts/validate-release.sh artifacts/release-manifest.json
                if [[ -n "${'$'}{OCTOPUS_URL:-}" && -n "${'$'}{OCTOPUS_SPACE:-}" && -n "${'$'}{OCTOPUS_API_KEY:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_SPACE and secure OCTOPUS_API_KEY."
                fi
            """.trimIndent()
        }
    }

    triggers {
        vcs { }
    }

    params {
        param("env.IMAGE_TAG", "%build.number%")
    }
})
