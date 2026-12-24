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
            name = "Backend tests"
            scriptContent = """
                python -m pip install -r applications/backend/requirements.txt
                cd applications/backend
                python -m pytest -q
            """.trimIndent()
        }

        script {
            name = "Frontend build"
            scriptContent = """
                cd applications/frontend
                npm install
                npm run build
            """.trimIndent()
        }

        script {
            name = "Terraform formatting"
            scriptContent = """
                terraform fmt -check -recursive terraform
                for env in dev qa prod; do
                  terraform -chdir="terraform/environments/${' init -backend=false -input=false
                  terraform -chdir="terraform/environments/$env" validate
                done
            """.trimIndent()
        }

        script {
            name = "Build and publish images; create Octopus release and deploy Dev"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${ACR_LOGIN_SERVER:-}" || -z "${IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG in TeamCity parameters."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_API_KEY and OCTOPUS_SPACE."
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
            name = "Build and publish images; create Octopus release and deploy Dev"
            scriptContent = """
                set -euo pipefail
                if [[ -z "${ACR_LOGIN_SERVER:-}" || -z "${IMAGE_TAG:-}" ]]; then
                  echo "Image publishing skipped: configure ACR_LOGIN_SERVER and IMAGE_TAG in TeamCity parameters."
                  exit 0
                fi
                bash deployment/octopus/scripts/build-and-push-images.sh
                if [[ -n "${OCTOPUS_URL:-}" ]]; then
                  bash deployment/octopus/scripts/create-release-and-deploy-dev.sh
                else
                  echo "Octopus release skipped: configure OCTOPUS_URL, OCTOPUS_API_KEY and OCTOPUS_SPACE."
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
