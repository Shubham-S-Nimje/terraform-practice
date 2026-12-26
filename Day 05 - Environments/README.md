# Day 05: Project Environments, .tfvars Files, Workspaces and Taint

**Author:** Shubham Nimje

## What I learned today

- What project environments are (DEV, SIT, UAT, PILOT, PROD)
- Keeping environment-specific values in `.tfvars` files
- The difference between **declaring** a variable (`.tf`) and **assigning** its value (`.tfvars`)
- Terraform workspaces: a separate state file for every environment
- Giving each environment its own instance name and size
- Recreating a damaged resource with `taint` / `-replace`

---

## 1. Environments of a project

An **environment** is the platform needed to run the application: servers, database, storage, network and so on. One project usually has several environments:

| Environment | Used by | Purpose |
|---|---|---|
| **DEV** | Developers | Code integration testing |
| **SIT / QA** | Testers | System Integration Testing |
| **UAT** | Client | User Acceptance Testing |
| **PILOT** | Team | Pre-production and performance testing |
| **PROD** | End users | Live environment (most critical) |

- **Non-PROD:** DEV, SIT, UAT, PILOT
- **PROD:** live and critical

The infrastructure differs from environment to environment. For example, non-PROD may use `t3.micro` while PROD uses a bigger instance. The **script stays the same, only the values change**. To do that, each environment gets its own variable values file.

---

## 2. Declaring vs assigning variables

This was the main lesson of the day.

| Job | File type | What goes inside | When Terraform reads it |
|---|---|---|---|
| **Declare** a variable | `.tf` | `variable "ami" { type = string }` | Always, automatically |
| **Assign** a value | `.tfvars` | `ami = "ami-0960..."` | Only when passed with `--var-file` |

Rules:

- Every variable must be declared **exactly once** in some `.tf` file. The file name does not matter (here they are in `main.tf`).
- A `.tfvars` file contains only `name = value` lines, never `variable { }` blocks.
- Terraform loads **every** `.tf` file in the folder automatically, so environment files must **not** be `.tf` files.

---

## 3. Project structure

```
Day 05 - Environments/
├── provider.tf
├── main.tf               # variable declarations + EC2 resource
├── output-vars.tf
├── inputs-dev.tfvars     # values for DEV
├── inputs-sit.tfvars     # values for SIT
├── inputs-uat.tfvars     # values for UAT
└── inputs-prod.tfvars    # values for PROD
```

### main.tf

```hcl
variable "ami" {
  description = "Amazon Machine Image (AMI) id"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "key_name" {
  description = "Name of an existing EC2 key pair used for SSH"
  type        = string
}

variable "instance_name" {
  description = "Name tag of the instance, different for each environment"
  type        = string
}

resource "aws_instance" "shubham_ec2_vm" {
  ami             = var.ami
  instance_type   = var.instance_type
  key_name        = var.key_name
  security_groups = ["default"]

  tags = {
    Name = var.instance_name
  }
}
```

The variables have **no default**, so the script cannot run without a `.tfvars` file. That stops it from creating something in the wrong environment by accident.

### The .tfvars files

```hcl
# inputs-dev.tfvars
ami           = "ami-0960c2f9139091f16"
instance_type = "t3.micro"
key_name      = "shubhamdrive"
instance_name = "Dev-Server"
```

| File | `instance_type` | `instance_name` |
|---|---|---|
| `inputs-dev.tfvars` | `t3.micro` | `Dev-Server` |
| `inputs-sit.tfvars` | `t3.micro` | `Sit-Server` |
| `inputs-uat.tfvars` | `t8i.micro` | `Uat-Server` |
| `inputs-prod.tfvars` | `c7i-flex.large` | `Prod-Server` |

### output-vars.tf

```hcl
output "workspace" {
  value = terraform.workspace
}

output "ec2_vm_public_ip" {
  value = aws_instance.shubham_ec2_vm.public_ip
}

output "ec2_private_ip" {
  value = aws_instance.shubham_ec2_vm.private_ip
}

output "ec2_complete_info" {
  value = {
    id                = aws_instance.shubham_ec2_vm.id
    name              = aws_instance.shubham_ec2_vm.tags["Name"]
    instance_type     = aws_instance.shubham_ec2_vm.instance_type
    availability_zone = aws_instance.shubham_ec2_vm.availability_zone
    public_ip         = aws_instance.shubham_ec2_vm.public_ip
    private_ip        = aws_instance.shubham_ec2_vm.private_ip
  }
}
```

`terraform.workspace` is a built-in value holding the name of the current workspace.

---

## 4. Why `.tfvars` alone is not enough: workspaces

With only `.tfvars` files there is still **one** `terraform.tfstate` for the folder. Running:

```sh
terraform apply --var-file=inputs-dev.tfvars
terraform apply --var-file=inputs-prod.tfvars
```

does **not** create a second instance. The second command **changes the dev instance into prod**, because Terraform sees one resource in one state file.

**Workspaces** fix this. Each workspace has its own state file, so the same script manages each environment separately.

```
terraform.tfstate.d/
├── dev/terraform.tfstate
├── sit/terraform.tfstate
├── uat/terraform.tfstate
└── prod/terraform.tfstate
```

### Workspace commands

| Command | What it does |
|---|---|
| `terraform workspace show` | Shows the current workspace |
| `terraform workspace list` | Lists all workspaces (`*` marks the current one) |
| `terraform workspace new dev` | Creates the `dev` workspace and switches to it |
| `terraform workspace select dev` | Switches to the `dev` workspace |
| `terraform workspace delete dev` | Deletes a workspace (its resources must be destroyed first) |

> Every folder starts with a workspace called `default`, which uses the normal `terraform.tfstate` file.

---

## 5. Steps I followed

1. Initialize:
   ```sh
   terraform init
   ```
2. Create a workspace for each environment:
   ```sh
   terraform workspace new dev
   terraform workspace new sit
   terraform workspace new uat
   terraform workspace new prod
   terraform workspace list
   ```
3. Validate:
   ```sh
   terraform fmt
   terraform validate
   ```
4. Create the DEV environment:
   ```sh
   terraform workspace select dev
   terraform apply --var-file=inputs-dev.tfvars --auto-approve
   ```
   Result: **Dev-Server** (`t3.micro`), state in `terraform.tfstate.d/dev/`.
5. Create the PROD environment:
   ```sh
   terraform workspace select prod
   terraform apply --var-file=inputs-prod.tfvars --auto-approve
   ```
   Result: **Prod-Server** (`c7i-flex.large`), state in `terraform.tfstate.d/prod/`. The Dev-Server was not touched.
6. Destroy each environment from its own workspace, with the same `.tfvars` file:
   ```sh
   terraform workspace select dev
   terraform destroy --var-file=inputs-dev.tfvars --auto-approve

   terraform workspace select prod
   terraform destroy --var-file=inputs-prod.tfvars --auto-approve
   ```

> Always check `terraform workspace show` before `apply` or `destroy`, so you do not change the wrong environment.

---

## 6. Taint and replace: recreate a damaged resource

Sometimes a resource exists but is broken, for example an EC2 VM that got damaged or misconfigured from inside. The `.tf` code has not changed, so `terraform apply` sees nothing to do. To force Terraform to **delete and recreate** that one resource, mark it for replacement.

Example with two resources:

```hcl
resource "aws_instance" "vm1" {
  # configuration
}

resource "aws_s3_bucket" "abt1" {
  # configuration
}
```

If `vm1` is damaged, only `vm1` should be recreated. The bucket must stay as it is.

### Old way: `terraform taint`

```sh
terraform taint aws_instance.vm1
terraform apply --auto-approve
```

- `taint` marks the resource as *tainted* in the state file. Nothing changes in AWS yet.
- On the next `apply`, Terraform **destroys and recreates** the tainted resource. The plan shows it as `-/+ (tainted)`.
- To cancel before applying: `terraform untaint aws_instance.vm1`.

### New way (recommended): `-replace`

```sh
terraform apply -replace="aws_instance.vm1"
```

- Does the same thing in **one step** and shows the replacement in the plan before you confirm.
- `terraform taint` is deprecated since Terraform v0.15.2. Use `-replace` instead.
- It can also be previewed first: `terraform plan -replace="aws_instance.vm1"`.

### Resource address examples

The address is the same one shown by `terraform state list`:

| Resource | Address to use |
|---|---|
| Normal resource | `aws_instance.shubham_ec2_vm` |
| Resource with `count` (Day 03) | `aws_instance.shubham_ec2_vm[0]` |
| Resource inside a module (Day 04) | `module.my_ec2.aws_instance.shubham_ec2_vm` |

> With workspaces, replacement only affects the **current** workspace. For this project the environment's `.tfvars` is also needed:
> ```sh
> terraform workspace select dev
> terraform apply -replace="aws_instance.shubham_ec2_vm" --var-file=inputs-dev.tfvars
> ```
> Replacing an EC2 instance gives it a **new instance id and a new public IP**.

---

## 7. Problems I faced and fixes

### a) `Duplicate variable declaration`

The course notes say to create `inputs-dev.tf`, `inputs-sit.tf` and so on, and run `terraform apply --var-file=inputs-dev.tf`. I did that, and `terraform init` failed:

```
Error: Duplicate variable declaration
  on inputs-pilot.tf line 1:
   1: variable "ami" {
A variable named "ami" was already declared at inputs-dev.tf:1,1-15.
```

Terraform loads all `.tf` files together, so `ami`, `instance_type` and `key_name` were declared five times. Environment files must be `.tfvars`, not `.tf`. The workspaces part of the notes uses the correct `dev.tfvars` style.

### b) Files renamed to `.tfvar`

After renaming to `.tfvar` (missing **s**), Terraform ignored the files completely. Then no variable was declared anywhere:

```
Error: Reference to undeclared input variable
  on main.tf line 2:
   2:   ami = var.ami
An input variable with the name "ami" has not been declared.
```

Fix: the extension is `.tfvars`, and the `variable { }` blocks must be in a `.tf` file (moved into `main.tf`). Outputs must also stay in a `.tf` file (`output-vars.tf`), not `.tfvars`.

### c) `Given variables file dev.tfvars does not exist`

The command used `dev.tfvars`, but the file is named `inputs-dev.tfvars`. The name after `--var-file=` must match the file name exactly.

### d) `Variable declaration in .tfvars file`

```
Error: Variable declaration in .tfvars file
  on inputs-dev.tfvars line 1:
   1: variable "ami" {
A .tfvars file is used to assign values to variables that have already
been declared in .tf files, not to declare new variables.
```

The `.tfvars` files still had `variable "ami" { ... }` blocks. Fix: keep only `ami = "..."` style lines in `.tfvars`, and declare the variables in a `.tf` file.

---

## Quick revision

- Same script, different values per environment, kept in `.tfvars` files.
- `.tf` declares (`variable "x" {}`) and is always loaded. `.tfvars` assigns (`x = "value"`) and is loaded only with `--var-file`.
- One folder means one state. Use workspaces for a separate state per environment.
- `terraform workspace new | select | show | list`.
- Select the workspace first, then apply with that environment's `.tfvars`.
- `terraform.workspace` gives the current workspace name inside the script.
- Recreate one damaged resource with `terraform apply -replace="<address>"` (old way: `terraform taint` + `apply`).
