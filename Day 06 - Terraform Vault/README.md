# Day 06: HashiCorp Vault with Terraform

**Author:** Shubham Nimje

## What I learned today

- What Vault is and why secrets should not be written in Terraform scripts
- Installing and running a Vault server (dev mode) on an Ubuntu EC2 instance
- KV secrets engine, AppRole authentication, policies and roles
- Reading a secret from Vault inside a Terraform script
- Keeping Vault credentials out of Git
- Errors I hit while connecting Terraform to Vault

---

## 1. What is Vault?

- **Vault** is a tool by **HashiCorp** for managing **secrets**: passwords, tokens, API keys and any other sensitive data.
- Examples where Terraform needs secrets:
  1. Creating an **RDS** instance needs a DB username and password.
  2. Creating an **IAM user** needs a username and password.
- Writing these values directly in a `.tf` file is **not recommended**. Anyone who sees the code or the Git repo sees the secret.
- With Vault, secrets are stored in one secure place, and Terraform **reads them at run time**.

```
           (1) login with role_id + secret_id
Terraform ───────────────────────────────────▶ Vault server (EC2 :8200)
    ▲                                                │
    │          (2) returns the secret value          │
    └────────────────────────────────────────────────┘
    │
    │ (3) uses the value in a resource
    ▼
  AWS (EC2 instance with a tag read from Vault)
```

---

## 2. Vault server setup (on EC2)

Documentation: https://developer.hashicorp.com/vault/tutorials/getting-started/getting-started-install

### Step 1: create an Ubuntu EC2 instance and connect to it

```sh
ssh -i shubhamdrive.pem ubuntu@<vault-ec2-public-ip>
```

### Step 2: install Vault

```sh
# Install gpg
sudo apt update && sudo apt install gpg

# Download the HashiCorp signing key to a new keyring
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

# Verify the key's fingerprint
gpg --no-default-keyring --keyring /usr/share/keyrings/hashicorp-archive-keyring.gpg --fingerprint

# Add the HashiCorp repo to the package manager
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list

# Update packages and install Vault
sudo apt update
sudo apt install vault

vault -v
```

### Step 3: start the Vault server (port 8200)

```sh
vault server -dev -dev-listen-address="0.0.0.0:8200"
```

- `-dev` starts a **development server**: already unsealed, and everything is stored **in memory**.
- At start-up it prints a **Root Token**. Copy it, because it is needed to log in to the UI and the CLI.
- This terminal stays busy while the server runs. Do not close it.

> ⚠️ **Dev mode is for practice only.** When the server stops, all secrets, policies, roles and AppRole settings are lost, and the next start gives a **new root token and new role_id**.

### Step 4: open the Vault UI

- In the EC2 security group, add an inbound rule for **TCP 8200** with source **My IP**. Do not open it to `0.0.0.0/0`, because the dev server uses plain HTTP.
- Open `http://<vault-ec2-public-ip>:8200` in a browser and log in with the root token.

### Step 5: enable the KV secrets engine and store a secret

In the UI: **Secrets engines → Enable new engine → KV**, path **`kv`**, version **2**. Then create a secret:

- Path: **`test-secret`**
- Key: **`username`**, value: any text

The same can be done from the CLI:

```sh
vault secrets enable -path=kv kv-v2
vault kv put -mount=kv test-secret username=<value>
vault kv get -mount=kv test-secret
```

> The mount (`kv`), secret path (`test-secret`) and key (`username`) must exactly match what the Terraform script reads.

### Step 6: open a second SSH terminal to the Vault server

The first terminal is running the server, so open a **new terminal and SSH into the same EC2 instance**. All `vault` commands below run **on the EC2 instance**, not on Windows.

### Step 7: set the Vault address and enable AppRole

```sh
export VAULT_ADDR='http://127.0.0.1:8200'
vault status                 # should show: Sealed false
vault login <root-token>
vault auth enable approle
```

**AppRole** is a login method made for machines and tools like Terraform. A tool logs in with a **role_id** (like a username) and a **secret_id** (like a password).

### Step 8: create a policy

A policy decides **what** a login is allowed to do.

```sh
vault policy write terraform - <<EOF
path "*" {
  capabilities = ["list", "read"]
}

path "secrets/data/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

path "kv/data/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

path "secret/data/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

path "auth/token/create" {
  capabilities = ["create", "read", "update", "list"]
}
EOF
```

> `path "*"` with read/list is very broad. That is fine for practice. In real projects, give only the paths that are needed.

### Step 9: create a role that uses the policy

```sh
vault write auth/approle/role/terraform \
    secret_id_ttl=10m \
    token_num_uses=10 \
    token_ttl=20m \
    token_max_ttl=30m \
    secret_id_num_uses=40 \
    token_policies=terraform
```

| Setting | Meaning |
|---|---|
| `secret_id_ttl=10m` | A secret_id is valid for **10 minutes** only |
| `secret_id_num_uses=40` | A secret_id can be used for 40 logins |
| `token_ttl=20m` / `token_max_ttl=30m` | The login token lasts 20 minutes (max 30) |
| `token_num_uses=10` | The token can be used for 10 requests |
| `token_policies=terraform` | Logins get the `terraform` policy from Step 8 |

### Step 10: generate role_id and secret_id

```sh
vault read auth/approle/role/terraform/role-id
vault write -f auth/approle/role/terraform/secret-id
```

Copy the **`role_id`** and the **`secret_id`**. The second command also prints `secret_id_accessor`. That is **not** the secret_id, so do not copy it.

---

## 3. Terraform script (on Windows)

```
Day 06 - Terraform Vault/
├── provider.tf                  # AWS + Vault providers
├── variables.tf                 # Vault address, role_id, secret_id (sensitive)
├── main.tf                      # read the secret, create EC2 with it
├── vault.auto.tfvars.example    # template for the local values file
└── vault.auto.tfvars            # real values: LOCAL ONLY, in .gitignore
```

### provider.tf

```hcl
provider "aws" {
  region = "ap-south-1"
}

provider "vault" {
  address          = var.vault_address
  skip_child_token = true

  auth_login {
    path = "auth/approle/login"
    parameters = {
      role_id   = var.vault_role_id
      secret_id = var.vault_secret_id
    }
  }
}
```

- `auth_login` logs in to Vault with AppRole.
- `skip_child_token = true` makes Terraform use the login token directly instead of creating a child token.

### variables.tf

```hcl
variable "vault_address" {
  type = string
}

variable "vault_role_id" {
  type      = string
  sensitive = true
}

variable "vault_secret_id" {
  type      = string
  sensitive = true
}
```

`sensitive = true` hides the value in `plan` and `apply` output.

### main.tf

```hcl
data "vault_kv_secret_v2" "example" {
  mount = "kv"
  name  = "test-secret"
}

resource "aws_instance" "shubham_vm" {
  ami           = "ami-0960c2f9139091f16"
  instance_type = "t3.micro"

  tags = {
    Secret = data.vault_kv_secret_v2.example.data["username"]
  }
}
```

- A **`data`** block only **reads** existing information. It does not create anything.
- `data.vault_kv_secret_v2.example.data["username"]` is the value of the `username` key inside `kv/test-secret`.

### Keeping the Vault credentials out of Git

The course notes put `role_id` and `secret_id` directly in the provider block. That is the same mistake as hard-coding AWS keys. Instead:

1. Copy `vault.auto.tfvars.example` to `vault.auto.tfvars` and fill in the real values.
2. Files ending in **`.auto.tfvars`** are loaded **automatically**, so no `--var-file` is needed.
3. `*.auto.tfvars` is in `.gitignore`, so the real values are never pushed.

---

## 4. Steps I followed

1. Set up the Vault server (Steps 1–10 above) and copy the role_id and secret_id.
2. Put the Vault address, role_id and secret_id in `vault.auto.tfvars`.
3. On Windows, in the Day 06 folder, initialize. This downloads the **vault** provider too:
   ```sh
   terraform init
   ```
4. Validate and plan **within 10 minutes** of creating the secret_id:
   ```sh
   terraform validate
   terraform plan
   ```
5. Create the instance:
   ```sh
   terraform apply --auto-approve
   ```
6. Check the instance in the EC2 console. Its **Secret** tag contains the value read from Vault.
7. Clean up: `terraform destroy --auto-approve`, then terminate the Vault EC2 instance.

---

## 5. Important: secrets still end up in the state file

Vault keeps secrets **out of the code**, but a value read with a `data` block is saved **in plain text in `terraform.tfstate`**. This is one more reason why `*.tfstate` is never pushed to Git.

Newer Vault provider versions offer **ephemeral resources**, whose values are not stored in state. That is why the deprecation warning below appears.

---

## 6. Problems I faced and fixes

### a) `vault: command not found`

```
shubh@NIMJE MINGW64 ~
$ vault policy write terraform - <<EOF
bash: vault: command not found
```

The command ran in Git Bash on **Windows** (`MINGW64`), where Vault is not installed. Vault is installed on the EC2 instance. Fix: open a second terminal, SSH into the Vault EC2 instance (Step 6) and run the `vault` commands there.

### b) `invalid role or secret ID`

```
Error: Error making API request.
URL: PUT http://<vault-ip>:8200/v1/auth/approle/login
Code: 400. Errors:
* invalid role or secret ID
```

Terraform reached Vault, but the login was refused. Possible causes:

1. **The secret_id expired.** `secret_id_ttl=10m` means it works for only 10 minutes. Generate a new one and run `plan` right away.
2. **`secret_id_accessor` was copied** instead of `secret_id`. Both look like UUIDs.
3. **The Vault dev server was restarted**, so the role and its role_id no longer existed (see c).

### c) `No value found at auth/approle/role/terraform/role-id`

```
ubuntu@terraform-vault:~$ vault read auth/approle/role/terraform/role-id
No value found at auth/approle/role/terraform/role-id
```

The `terraform` role did not exist. The dev server had been restarted, and dev mode keeps everything in memory. Fix: log in with the new root token and redo Steps 5–10, then put the new role_id and secret_id in `vault.auto.tfvars`.

### d) Deprecation warning for `vault_kv_secret_v2`

```
Warning: Deprecated Resource
  with data.vault_kv_secret_v2.example
Deprecated. Please use new Ephemeral KVV2 Secret resource `vault_kv_secret_v2` instead
```

I use Vault provider **v5.14**, where the `data` source is deprecated in favour of an **ephemeral** resource. The data source still works, so this is only a warning. An ephemeral value cannot be stored in a normal argument like `tags`, so this example (secret as a tag) keeps using the data source. For real passwords, for example an RDS password, ephemeral values go into **write-only** arguments such as `password_wo`, so the password never reaches the state file.

---

## Assignment

Create an **AWS RDS instance** by reading `db_username` and `db_pwd` from the Vault server.

Hint: store both keys in one KV secret, for example `kv/rds-creds`, and read them with `data["db_username"]` and `data["db_pwd"]`. Run `terraform destroy` right after practice, because RDS quickly goes beyond the free tier.

---

## Quick revision

- Vault = a secure store for secrets. Terraform reads secrets at run time instead of hard-coding them.
- Dev server: `vault server -dev`. In memory only, so a restart wipes everything.
- KV v2 engine stores secrets; AppRole (`role_id` + `secret_id`) lets Terraform log in; a policy controls access.
- `secret_id_ttl=10m` means generate a fresh secret_id before running Terraform.
- Read with `data "vault_kv_secret_v2"` and `data.<...>.data["key"]`.
- Keep role_id and secret_id in a git-ignored `*.auto.tfvars`. Secret values still land in `terraform.tfstate`.
