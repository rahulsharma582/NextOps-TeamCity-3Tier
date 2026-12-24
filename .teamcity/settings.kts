import jetbrains.buildServer.configs.kotlin.*
import jetbrains.buildServer.configs.kotlin.buildSteps.script
import jetbrains.buildServer.configs.kotlin.triggers.vcs
version = "2024.12"
project { buildType(ValidateAndTest) }
object ValidateAndTest : BuildType({
 name = "01 - Validate and Test"
 vcs { root(DslContext.settingsRoot) }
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
   scriptContent = "terraform fmt -check -recursive terraform"
  }
 }
 triggers { vcs { } }
})
