# Day 02: Variables in Terraform (Input and Output)

**Author:** Shubham Nimje

## What I learned today

- What variables are and why we use them
- Input variables: removing hard-coded values from the script
- Output variables: printing values after `terraform apply`
- Splitting a project into multiple `.tf` files
- Fixing a deprecation warning that appears with AWS provider v6

---

## 1. What are variables?

- Variables store data in **key = value** format, for example `instance_type = "t3.micro"`.
- On Day 01 the AMI, instance type and key name were hard-coded inside the resource. With variables, those values move out of the resource script, so the same script can be reused with different values.
- Variables are usually kept in a separate `.tf` file (here: `input-vars.tf`).

## 2. Types of variables

| Type | Purpose | Examples |
|---|---|---|
| **Input variables** | Supply values **to** the script | AMI, instance type, key name, security group |
| **Output variables** | Get values **from** the script after it runs | EC2 public IP, S3 bucket info, RDS endpoint, IAM user info |

---

## 3. Project structure

Terraform reads **every** `.tf` file in the folder together, so the code can be split by purpose:

```
Day 02 - Variables/
├── provider.tf      # AWS provider and region
├── input-vars.tf    # input variables
├── main.tf          # the EC2 resource, using the variables
└── output-vars.tf   # output variables
```

### provider.tf

```hcl
provider "aws" {
  region = "ap-south-1"
}
```

Credentials come from `aws configure` (see Day 01), not from this file.

### input-vars.tf: declaring input variables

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

- `description`: what the variable is for (documentation).
- `type`: the kind of value (`string`, `number`, `bool`, `list`, `map` ...).
- `default`: the value used when no other value is given. If a variable has no default, Terraform asks for it when you run `plan` or `apply`.

### main.tf: using the variables

Variables are accessed with `var.<name>`:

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

> **Old vs new syntax:** older tutorials write `ami = "${var.ami}"`. That still works, but since Terraform 0.12 the plain form `ami = var.ami` is preferred. `terraform fmt` and `validate` recommend it. Use `"${...}"` only when mixing a variable into a longer string, for example `"server-${var.env}"`.

### output-vars.tf: output variables

Output values are read from the resource with `<resource_type>.<resource_name>.<attribute>`:

```hcl
output "ec2_vm_public_ip" {
  value = aws_instance.shubham_ec2_vm.public_ip
}

output "ec2_private_ip" {
  value = aws_instance.shubham_ec2_vm.private_ip
}

output "ec2_subnet_id" {
  value = aws_instance.shubham_ec2_vm.subnet_id
}

output "ec2_complete_info" {
  value = {
    id                = aws_instance.shubham_ec2_vm.id
    arn               = aws_instance.shubham_ec2_vm.arn
    instance_type     = aws_instance.shubham_ec2_vm.instance_type
    availability_zone = aws_instance.shubham_ec2_vm.availability_zone
    public_ip         = aws_instance.shubham_ec2_vm.public_ip
    private_ip        = aws_instance.shubham_ec2_vm.private_ip
    public_dns        = aws_instance.shubham_ec2_vm.public_dns
  }
}
```

After `terraform apply` finishes, these values are printed under **Outputs:** in the terminal.

---

## 4. Steps I followed

1. Go to the Day 02 folder and initialize Terraform:
   ```sh
   terraform init
   ```
2. Format and validate:
   ```sh
   terraform fmt
   terraform validate
   ```
3. Check the plan. The variable values appear in place of `var.*`:
   ```sh
   terraform plan
   ```
4. Create the EC2 instance:
   ```sh
   terraform apply --auto-approve
   ```
   At the end, Terraform prints the outputs (public IP, private IP, subnet id, instance info).
5. Show the outputs again at any time without re-running apply:
   ```sh
   terraform output
   terraform output ec2_vm_public_ip
   ```
6. Delete the instance when done:
   ```sh
   terraform destroy --auto-approve
   ```

### Overriding a variable value

The `default` can be replaced at run time without editing the file:

```sh
terraform apply -var="instance_type=t3.small"
```

---

## 5. Problem I faced: deprecation warning

When I first wrote the "complete info" output as the whole resource object:

```hcl
output "ec2_complete_info" {
  value = aws_instance.shubham_ec2_vm
}
```

`terraform validate` showed this warning:

```
Warning: Deprecated value used
  on output-vars.tf line 14, in output "ec2_complete_info":
  The deprecation originates from aws_instance.shubham_ec2_vm.network_interface

network_interface is deprecated. To specify the primary network interface,
use primary_network_interface instead.
```

**Why:** I am using AWS provider **v6** (see `.terraform.lock.hcl`). In v6 the `network_interface` attribute of `aws_instance` is deprecated. Outputting the whole object includes every attribute, `network_interface` too, so Terraform warns. The course notes were written for an older provider version.

**Fix:** output only the attributes that are needed (shown in `output-vars.tf` above). The warning is gone and the output is shorter and easier to read.

---

## Quick revision

- Input variable: `variable "name" { default = ... }`, used as `var.name`.
- Output variable: `output "name" { value = ... }`, shown after apply or with `terraform output`.
- Attribute reference: `<resource_type>.<resource_name>.<attribute>`.
- All `.tf` files in a folder are loaded together, so split them by purpose.
- Prefer `var.x` over `"${var.x}"`.
