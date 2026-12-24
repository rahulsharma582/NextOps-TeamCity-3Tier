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
                  bash -n "${'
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
                terraform fmt -check -recursive terraform
                for env in dev qa prod; do
                  terraform -chdir="terraform/environments/${' init -backend=false -input=false
                  terraform -chdir="terraform/environments/$env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Build images and create Octopus Dev release"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${'$'}{ACR_LOGIN_SERVER:-}" || -z "${'$'}{IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${'$'}{OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL and secure OCTOPUS_API_KEY."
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
}script"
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
                terraform fmt -check -recursive terraform
                for env in dev qa prod; do
                  terraform -chdir="terraform/environments/$env" init -backend=false -input=false
                  terraform -chdir="terraform/environments/$env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Build images and create Octopus Dev release"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${'$'}{ACR_LOGIN_SERVER:-}" || -z "${'$'}{IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${'$'}{OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL and secure OCTOPUS_API_KEY."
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
}env" init -backend=false -input=false
                  terraform -chdir="terraform/environments/$env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Build images and create Octopus Dev release"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${'$'}{ACR_LOGIN_SERVER:-}" || -z "${'$'}{IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${'$'}{OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL and secure OCTOPUS_API_KEY."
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
}script"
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
                terraform fmt -check -recursive terraform
                for env in dev qa prod; do
                  terraform -chdir="terraform/environments/$env" init -backend=false -input=false
                  terraform -chdir="terraform/environments/$env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Build images and create Octopus Dev release"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${'$'}{ACR_LOGIN_SERVER:-}" || -z "${'$'}{IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${'$'}{OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL and secure OCTOPUS_API_KEY."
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
