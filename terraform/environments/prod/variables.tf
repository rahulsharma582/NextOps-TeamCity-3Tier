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
variable "acr_name" {
  description = "Globally unique 5-50 character Azure Container Registry name; required when a compute target is enabled."
  type        = string
  default     = null
  nullable    = true
}
variable "postgres_server_name" {
  type     = string
  default  = null
  nullable = true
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
variable "app_service_sku" {
  type    = string
  default = "B1"
}
variable "aks_node_count" {
  type    = number
  default = 2
}
variable "aks_node_vm_size" {
  type    = string
  default = "Standard_B2s"
}
