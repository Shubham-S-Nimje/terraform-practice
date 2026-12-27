provider "aws" {
  region = "ap-south-1"

  # Credentials come from `aws configure`, never from this file.
}

provider "vault" {
  address          = var.vault_address
  skip_child_token = true

  # Log in to Vault with the AppRole created on the Vault server
  auth_login {
    path = "auth/approle/login"
    parameters = {
      role_id   = var.vault_role_id
      secret_id = var.vault_secret_id
    }
  }
}
