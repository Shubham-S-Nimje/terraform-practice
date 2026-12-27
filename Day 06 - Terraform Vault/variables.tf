variable "vault_address" {
  description = "Vault server URL, e.g. http://<vault-ec2-public-ip>:8200"
  type        = string
}

variable "vault_role_id" {
  description = "AppRole role_id"
  type        = string
  sensitive   = true
}

variable "vault_secret_id" {
  description = "AppRole secret_id (expires after secret_id_ttl, 10 minutes here)"
  type        = string
  sensitive   = true
}
