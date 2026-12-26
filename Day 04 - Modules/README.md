# Day 04: Terraform Modules (EC2 + S3)

**Author:** Shubham Nimje

## What I learned today

- What a Terraform module is and why modules give re-usability
- Root module vs child modules
- Setting up a project with `ec2` and `s3` child modules
- Calling child modules from the root module
- Passing values from a child module to the root module with outputs
- Creating an S3 bucket (and the new way to enable versioning)

---

## 1. What is a module?

- A **module** is a set of Terraform configuration files kept in **one directory**.
- One module can have one or more `.tf` files, for example `main.tf`, `inputs.tf`, `outputs.tf`.
- Every Terraform project is already a module, called the **root module**. The folder where you run `terraform` commands is the root module.
- A module can call other modules, called **child modules**. For example, a project can have `ec2`, `s3` and `rds` as child modules.
- **Benefit: re-usability.** Write the EC2 code once in a module and call it from many projects or environments.

> Terraform commands are always run from the **root module**. The root module then calls the child modules.

---

## 2. Project structure

```
Day 04 - Modules/              ← root module (run terraform here)
├── provider.tf                # AWS provider and region
├── main.tf                    # calls the child modules
├── outputs.tf                 # root outputs, read from child modules
└── modules/
    ├── ec2/                   ← child module
    │   ├── inputs.tf
    │   ├── main.tf
    │   └── outputs.tf
    └── s3/                    ← child module
        ├── inputs.tf
        ├── main.tf
        └── outputs.tf
```

### Setup steps

1. Create the project directory: `Day 04 - Modules`.
2. Create a `modules` directory inside it.
3. Create `ec2` and `s3` directories inside `modules`.
4. Create `inputs.tf`, `main.tf` and `outputs.tf` inside `modules/ec2`.
5. Create `inputs.tf`, `main.tf` and `outputs.tf` inside `modules/s3`.
6. Create `provider.tf` in the root module.
7. Create `main.tf` in the root module and call the child modules.
8. Create `outputs.tf` in the root module and read the child modules' outputs.

> The provider is configured **only once, in the root module**. Child modules use it automatically.

---

## 3. Child module: ec2

**modules/ec2/inputs.tf**

```hcl
variable "ami" {
  description = "Amazon Machine Image (AMI) id"
  type        = string
  default     = "ami-0960c2f9139091f16"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair used for SSH"
  type        = string
  default     = "shubhamdrive"
}
```

**modules/ec2/main.tf**

```hcl
resource "aws_instance" "shubham_ec2_vm" {
  ami             = var.ami
  instance_type   = var.instance_type
  key_name        = var.key_name
  security_groups = ["default"]

  tags = {
    Name = "LinuxVM"
  }
}
```

**modules/ec2/outputs.tf**

```hcl
output "ec2_public_ip" {
  value = aws_instance.shubham_ec2_vm.public_ip
}

output "ec2_private_ip" {
  value = aws_instance.shubham_ec2_vm.private_ip
}

output "ec2_subnet_id" {
  value = aws_instance.shubham_ec2_vm.subnet_id
}
```

## 4. Child module: s3

**modules/s3/inputs.tf**

```hcl
variable "s3_bucket_name" {
  description = "Globally unique S3 bucket name (lowercase letters, numbers and hyphens only)"
  type        = string
  default     = "shubham-00989"
}
```

**modules/s3/main.tf**

```hcl
resource "aws_s3_bucket" "shubham_s3" {
  bucket = var.s3_bucket_name
}

resource "aws_s3_bucket_versioning" "shubham_s3_versioning" {
  bucket = aws_s3_bucket.shubham_s3.id

  versioning_configuration {
    status = "Enabled"
  }
}
```

**modules/s3/outputs.tf**

```hcl
output "bucket_name" {
  value = aws_s3_bucket.shubham_s3.bucket
}

output "bucket_arn" {
  value = aws_s3_bucket.shubham_s3.arn
}
```

### S3 bucket naming rules

- Must be **globally unique** (across all AWS accounts in the world).
- 3–63 characters, only **lowercase letters, numbers, hyphens (`-`) and dots (`.`)**.
- **No underscores** and no capital letters. `shubham_00989` is invalid, `shubham-00989` is valid.

---

## 5. Root module

**provider.tf**

```hcl
provider "aws" {
  region = "ap-south-1"
}
```

**main.tf**: call each child module with `source` pointing to its folder:

```hcl
module "my_ec2" {
  source = "./modules/ec2"
}

module "my_s3" {
  source = "./modules/s3"
}
```

**outputs.tf**: read a child module's output with `module.<module_name>.<output_name>`:

```hcl
output "ec2_vm_public_ip" {
  value = module.my_ec2.ec2_public_ip
}

output "ec2_vm_private_ip" {
  value = module.my_ec2.ec2_private_ip
}

output "s3_bucket_name" {
  value = module.my_s3.bucket_name
}

output "s3_bucket_arn" {
  value = module.my_s3.bucket_arn
}
```

How values flow:

```
aws_instance.shubham_ec2_vm.public_ip
        │  (child output "ec2_public_ip" in modules/ec2/outputs.tf)
        ▼
module.my_ec2.ec2_public_ip
        │  (root output "ec2_vm_public_ip" in outputs.tf)
        ▼
printed after terraform apply
```

> The root module **cannot** read resources inside a child module directly (for example `aws_instance.shubham_ec2_vm`). It can only read what the child module exposes as an **output**.

---

## 6. Steps I followed

1. Go to the root module folder and initialize. `init` also installs the local modules (see `.terraform/modules/modules.json`):
   ```sh
   cd "Day 04 - Modules"
   terraform init
   ```
   > Run `terraform init` again whenever a new `module` block is added or a module's `source` changes.
2. Format all files, including the ones inside `modules/`, and validate:
   ```sh
   terraform fmt -recursive
   terraform validate
   ```
3. Check the plan. Resource addresses now include the module name, for example `module.my_ec2.aws_instance.shubham_ec2_vm`:
   ```sh
   terraform plan
   ```
4. Create the EC2 instance and the S3 bucket:
   ```sh
   terraform apply --auto-approve
   ```
5. See the outputs (EC2 IPs, bucket name and ARN):
   ```sh
   terraform output
   ```
6. Delete everything when done:
   ```sh
   terraform destroy --auto-approve
   ```
   > A bucket that still contains objects cannot be deleted. Empty it first, or set `force_destroy = true` on `aws_s3_bucket` for practice buckets.

---

## 7. Problems I faced and fixes

### a) `Duplicate output definition`

```
Error: Duplicate output definition
  on ouputs.tf line 5:
   5: output "ec2_public_ips" {
An output named "ec2_public_ips" was already defined at ouputs.tf:1
```

Two output blocks had the same name (copy-paste). Every output name must be unique within a module. Fix: give each output its own name.

Also: Terraform reads the file **saved on disk**. If VS Code still has unsaved changes, `validate` checks the old content. Save with Ctrl+S before running commands.

### b) `Unsupported attribute` on module outputs

```
Error: Unsupported attribute
  value = module.my_ec2.ec2_public_ips
This object does not have an attribute named "ec2_public_ips".
```

The root output asked for `ec2_public_ips`, but the ec2 module's `outputs.tf` did not define an output with that name. Fix: the name after `module.my_ec2.` must exactly match an output name in `modules/ec2/outputs.tf`.

### c) `Unsupported argument` on the S3 bucket

```
Error: Unsupported argument
  s3_bucket = var.s3_bucket_name
An argument named "s3_bucket" is not expected here.
```

`aws_s3_bucket` has no argument called `s3_bucket`. Fix: use `bucket = var.s3_bucket_name`. The resource docs in the Terraform Registry list the correct argument names.

### d) `versioning is deprecated` warning

```
Warning: Argument is deprecated
versioning is deprecated. Use the aws_s3_bucket_versioning resource instead.
```

The course notes use an inline `versioning { enabled = true }` block inside `aws_s3_bucket`. Since AWS provider v4 this is deprecated. Fix: use a separate `aws_s3_bucket_versioning` resource (see `modules/s3/main.tf`).

### e) `no such host` when running plan

```
Error: Retrieving AWS account details: validating provider credentials:
... dial tcp: lookup sts.ap-south-1.amazonaws.com: no such host
```

Before planning, Terraform calls AWS STS to check the credentials. My computer could not resolve the AWS address because the internet or DNS was not working at that moment. This was a network problem, not a code or credentials problem. Fix: reconnect to the internet (check WiFi, VPN or proxy) and run the command again.

---

## Quick revision

- Module = a folder of `.tf` files. The folder you run Terraform in is the root module.
- Call a child module: `module "name" { source = "./modules/xyz" }`.
- Read a child output: `module.<name>.<output>`. The root sees only outputs, not resources.
- Provider goes in the root module only.
- Run `terraform init` after adding a module, and `terraform fmt -recursive` to format sub-folders.
- S3: `bucket = ...`, a globally unique lowercase name without underscores, and versioning through `aws_s3_bucket_versioning`.
