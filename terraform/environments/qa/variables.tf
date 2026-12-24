variable "project" {
  type    = string
  default = "nextops"
}
variable "location" { type = string }
variable "address_space" { type = list(string) }
variable "subnets" {
  type = map(object({
    address_prefixes = list(string)
    delegation = optional(object({
      name = string
      service_delegation_name = string
    }))
  }))
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "deployment_target" {
  description = "Optional compute target. none creates only the shared network/monitoring foundation."
  type        = string
  default     = "none"
  validation {
    condition     = contains(["none", "vm", "appservice", "aks"], var.deployment_target)
    error_message = "deployment_target must be none, vm, appservice, or aks."
  }
}
variable "enable_data_services" {
  description = "Creates private PostgreSQL and private Key Vault resources; incurs Azure charges."
  type        = bool
  default     = false
}
variable "octopus_worker_subnet_cidr" {
  description = "Private CIDR of the Octopus worker allowed to SSH to the VM (for example 10.40.10.0/24 or one worker IP /32)."
  type        = string
  default     = null
  nullable    = true
}
variable "vm_acr_puller_object_id" {
  description = "Object ID of the Octopus service principal that authenticates to ACR when deploying to the private VM."
  type        = string
  default     = null
  nullable    = true
}
variable "teamcity_acr_pusher_object_id" {
  description = "Object ID of the dedicated TeamCity ACR push service principal."
  type        = string
  default     = null
  nullable    = true
}
variable "appservice_deployer_object_id" {
  description = "Object ID of the Octopus Azure service principal used to deploy Linux Web Apps."
  type        = string
  default     = null
  nullable    = true
}
variable "acr_name" {
  description = "Globally unique 5-50 character Azure Container Registry name; required when a compute target is enabled."
  type        = string
  default     = null
  nullable    = true
  validation {
    condition     = var.acr_name == null || can(regex("^[a-z0-9]{5,50}$", var.acr_name))
    error_message = "acr_name must contain 5-50 lowercase letters or numbers."
  }
}
variable "postgres_server_name" {
  type     = string
  default  = null
  nullable = true
  validation {
    condition     = var.postgres_server_name == null || can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.postgres_server_name))
    error_message = "postgres_server_name must be 3-63 lowercase letters, numbers or hyphens and cannot start/end with a hyphen."
  }
}
variable "postgres_admin_login" {
  type    = string
  default = "nextopsadmin"
}
variable "postgres_admin_password" {
  type      = string
  sensitive = true
  default   = null
  nullable  = true
}
variable "key_vault_name" {
  type     = string
  default  = null
  nullable = true
  validation {
    condition     = var.key_vault_name == null || can(regex("^[A-Za-z0-9][A-Za-z0-9-]{1,22}[A-Za-z0-9]$", var.key_vault_name))
    error_message = "key_vault_name must be 3-24 alphanumeric characters or hyphens and cannot start/end with a hyphen."
  }
}
variable "vm_admin_ssh_public_key" {
  type      = string
  sensitive = true
  default   = null
  nullable  = true
}
variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}
variable "app_service_name_prefix" {
  description = "Optional globally unique lowercase prefix for the two App Service names."
  type        = string
  default     = null
  nullable    = true
  validation {
    condition     = var.app_service_name_prefix == null || can(regex("^[a-z0-9][a-z0-9-]{0,49}[a-z0-9]$", var.app_service_name_prefix))
    error_message = "app_service_name_prefix must be 2-51 lowercase letters, numbers or hyphens and cannot start/end with a hyphen."
  }
}
variable "app_service_sku" {
  type    = string
  default = "B1"
}
variable "aks_deployer_object_id" {
  description = "Object ID of the Octopus Azure service principal used to deploy workloads to the private AKS cluster."
  type        = string
  default     = null
  nullable    = true
}
variable "aks_node_count" {
  type    = number
  default = 2
}
variable "aks_node_vm_size" {
  type    = string
  default = "Standard_B2s"
}
