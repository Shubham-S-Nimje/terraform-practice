# Day 03: Create Multiple EC2 Instances (count and locals)

**Author:** Shubham Nimje

## What I learned today

- Creating many copies of a resource with `count`
- Using `count.index` to give each copy different values
- Local values with `locals { }` and `local.<name>`
- Reading outputs from a resource that has `count` (splat `[*]` and `for`)
- Errors I hit and how I fixed them

---

## 1. Requirement

Create **2 EC2 instances** with one script, each with a different `Name` tag:

| Index | Name tag |
|---|---|
| 0 | Dev-Server |
| 1 | QA-Server |

Writing two `aws_instance` blocks would duplicate code. With `count`, one block creates both.

## 2. Project structure

```
Day 03 - Multiple Instances/
├── provider.tf      # AWS provider and region
├── input-vars.tf    # ami, instance_type, key_name
├── main.tf          # locals + EC2 resource with count
└── output-vars.tf   # outputs for all instances
```

`provider.tf` and `input-vars.tf` are the same as Day 02.

---

## 3. Key concepts

### `count`

`count` is a meta-argument available on every resource. It tells Terraform how many copies to create.

```hcl
resource "aws_instance" "shubham_ec2_vm" {
  count = 2
  ...
}
```

- Inside the block, `count.index` is the copy number, starting at **0** (0, 1, 2 ...).
- After `count` is set, the resource becomes a **list**: `aws_instance.shubham_ec2_vm[0]`, `aws_instance.shubham_ec2_vm[1]`.

### `locals`

Local values are named values used **inside** the script. Unlike input variables, they cannot be changed from outside with `-var`.

| | Input variable | Local value |
|---|---|---|
| Declare | `variable "name" { default = ... }` | `locals { name = ... }` |
| Use | `var.name` | `local.name` |
| Can be changed at run time | Yes (`-var`, `.tfvars`) | No |

> **Important:** the block is called `locals` (with **s**) but values are read with `local.` (**without s**). The course notes wrote `locals.instances_tags`, which gives an error.

---

## 4. The scripts

### main.tf

```hcl
locals {
  instances_tags = [
    {
      Name = "Dev-Server"
    },
    {
      Name = "QA-Server"
    }
  ]
}

resource "aws_instance" "shubham_ec2_vm" {
  # One instance per entry in instances_tags (2 here).
  # length() keeps the count and the tag list in sync.
  count = length(local.instances_tags)

  ami             = var.ami
  instance_type   = var.instance_type
  key_name        = var.key_name
  security_groups = ["default"]
  tags            = local.instances_tags[count.index]
}
```

How it works:

| `count.index` | `local.instances_tags[count.index]` | Instance |
|---|---|---|
| 0 | `{ Name = "Dev-Server" }` | `aws_instance.shubham_ec2_vm[0]` |
| 1 | `{ Name = "QA-Server" }` | `aws_instance.shubham_ec2_vm[1]` |

**Why `length()`?** The course version keeps a separate `instances_count = 2` in locals. If the count is changed to 3 but only 2 tags exist, the third instance fails with *index out of range*. `length(local.instances_tags)` always matches the list, so adding a third server only needs one new tag entry.

### output-vars.tf

```hcl
output "ec2_public_ips" {
  value = aws_instance.shubham_ec2_vm[*].public_ip
}

output "ec2_private_ips" {
  value = aws_instance.shubham_ec2_vm[*].private_ip
}

# One entry per instance, keyed by its Name tag
output "ec2_complete_info" {
  value = {
    for vm in aws_instance.shubham_ec2_vm : vm.tags["Name"] => {
      id                = vm.id
      instance_type     = vm.instance_type
      availability_zone = vm.availability_zone
      public_ip         = vm.public_ip
      private_ip        = vm.private_ip
      public_dns        = vm.public_dns
    }
  }
}
```

- `[*]` is the **splat** operator: it takes one attribute from every instance and returns a list, for example `["13.x.x.x", "3.x.x.x"]`.
- The `for` expression builds a map with one entry per instance, keyed by its Name tag:
  ```
  ec2_complete_info = {
    "Dev-Server" = { id = "i-...", public_ip = "...", ... }
    "QA-Server"  = { id = "i-...", public_ip = "...", ... }
  }
  ```
- One specific instance: `aws_instance.shubham_ec2_vm[0].public_ip` (Dev-Server) or `[1]` (QA-Server).

---

## 5. Steps I followed

1. Go to the Day 03 folder. Every day folder needs its own `init`:
   ```sh
   cd "Day 03 - Multiple Instances"
   terraform init
   ```
2. Format, validate and check the plan. It should show `Plan: 2 to add`:
   ```sh
   terraform fmt
   terraform validate
   terraform plan
   ```
3. Create both instances:
   ```sh
   terraform apply --auto-approve
   ```
4. Check the EC2 console (Mumbai region). **Dev-Server** and **QA-Server** are running.
5. See the outputs:
   ```sh
   terraform output
   ```
6. Delete both instances when done:
   ```sh
   terraform destroy --auto-approve
   ```

---

## 6. Problems I faced and fixes

### a) Ran the command in the wrong folder

Running `terraform apply` from the `Day 02 - Variables` folder showed old Day 02 data. Terraform only reads the `.tf` and `terraform.tfstate` files of the **current folder**. Fix: `cd` into the Day 03 folder and run `terraform init` there first.

### b) `Reference to undeclared resource` with `locals.`

```
Error: Reference to undeclared resource
  tags = locals.instances_tags[count.index]
A managed resource "locals" "instances_tags" has not been declared
```

Terraform treated `locals` as a resource type. Fix: use `local.instances_tags` (no **s**).

The same kind of error appears for a variable name that does not match its declaration, for example `var.instances_count` when the variable is declared as `instance_count`.

### c) `Missing resource instance key` in outputs

```
Error: Missing resource instance key
  id = aws_instance.shubham_ec2_vm.id
Because aws_instance.shubham_ec2_vm has "count" set, its attributes
must be accessed on specific instances.
```

With `count`, the resource is a list, so Terraform does not know which instance's `id` is meant. Fix: use `[*]` for all instances, `[0]`/`[1]` for one instance, or a `for` expression (see `output-vars.tf`).

### d) `No subnets found for the default VPC`

```
Error: creating EC2 Instance: ... api error MissingInput:
No subnets found for the default VPC 'vpc-...'. Please specify a subnet.
```

No `subnet_id` is given in the script, so AWS launches the instance into a default subnet of the default VPC. The default subnets had been deleted, so there was nowhere to launch it. The code was correct.

Fix: recreate the default subnets (free of cost):
- Console: **VPC → Subnets → Actions → Create default subnet**, once per Availability Zone (ap-south-1a, 1b, 1c), or
- CLI: `aws ec2 create-default-subnet --availability-zone ap-south-1a --region ap-south-1`

### e) Plan says "create" for instances that were already created

If an instance is terminated from the AWS console instead of with `terraform destroy`, Terraform finds it missing when it refreshes the state, so the next `plan` shows it as a new resource to add. Always delete Terraform-managed resources with `terraform destroy`.

---

## Quick revision

- `count = N` creates N copies; `count.index` goes from 0 to N-1.
- A resource with `count` is a list: use `[0]`, `[*]` or `for` to read it.
- `locals { }` to declare, `local.name` to use.
- `length(list)` keeps count and list in sync.
- Run Terraform from the right folder and `init` each new folder.
