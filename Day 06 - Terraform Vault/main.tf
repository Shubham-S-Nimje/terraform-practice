# Read the secret stored in Vault at kv/test-secret
data "vault_kv_secret_v2" "example" {
  mount = "kv"
  name  = "test-secret"
}

resource "aws_instance" "shubham_vm" {
  ami           = "ami-0960c2f9139091f16"
  instance_type = "t3.micro"

  tags = {
    # Value of the "username" key inside kv/test-secret
    Secret = data.vault_kv_secret_v2.example.data["username"]
  }
}
