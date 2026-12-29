# Day 07: EC2 Auto Scaling and S3 Bucket (with Modules)

**Author:** Shubham Nimje

## What I learned today

- What an Auto Scaling Group (ASG) is
- Why an ASG needs a launch template
- Launch template versions
- Creating an ASG and an S3 bucket as separate modules (same structure as Day 04)

---

## 1. Key concepts

### Auto Scaling Group (ASG)

An ASG keeps a set number of EC2 instances running and **creates instances by itself**:

| Setting | Meaning |
|---|---|
| `min_size = 1` | Never fewer than 1 instance |
| `desired_capacity = 2` | Normally keep 2 instances |
| `max_size = 3` | Never more than 3 instances |

If an instance stops or is terminated, the ASG creates a new one to get back to the desired count.

### Launch template

When the ASG creates an instance, it needs to know **what kind** of instance to create: AMI, instance type and so on. That "blueprint" is the **launch template**.

- **Launch template:** what each instance looks like.
- **ASG:** how many instances to run.

That is why there is no `aws_instance` resource today. Terraform creates the template and the ASG, and the **ASG creates the instances**.

---

## 2. Project structure

```
Day 07 - Ec2 Auto-scalling/
├── provider.tf
├── main.tf
└── modules/
    ├── asg/
    │   ├── inputs.tf
    │   └── main.tf
    └── s3/
        ├── inputs.tf
        └── main.tf
```

### provider.tf

```hcl
provider "aws" {
  region = "ap-south-1"
}
```

### main.tf (root module)

```hcl
module "my_asg" {
  source = "./modules/asg"
}

module "my_s3" {
  source = "./modules/s3"
}
```

### modules/asg/inputs.tf

```hcl
variable "ami" {
  description = "Amazon Machine Image"
  type        = string
  default     = "ami-0960c2f9139091f16"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}
```

### modules/asg/main.tf

```hcl
resource "aws_launch_template" "shubham_asg" {
  image_id      = var.ami
  instance_type = var.instance_type
}

resource "aws_autoscaling_group" "shubham_asg" {
  min_size           = 1
  desired_capacity   = 2
  max_size           = 3
  availability_zones = ["ap-south-1a", "ap-south-1b"]

  launch_template {
    id      = aws_launch_template.shubham_asg.id
    version = aws_launch_template.shubham_asg.latest_version
  }

  tag {
    key                 = "Name"
    value               = "ASG-Server"
    propagate_at_launch = true
  }
}
```

- `availability_zones`: the ASG spreads instances over these AZs, using the default subnet of each.
- `tag` with `propagate_at_launch = true`: every instance the ASG creates gets the name **ASG-Server**.

### modules/s3/inputs.tf

```hcl
variable "s3_bucket_name" {
  description = "S3 bucket name"
  type        = string
  default     = "shubham-day07"
}
```

### modules/s3/main.tf

```hcl
resource "aws_s3_bucket" "shubham_s3" {
  bucket = var.s3_bucket_name
}
```

---

## 3. Steps I followed

```sh
cd "Day 07 - Ec2 Auto-scalling"
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Then check:

1. **EC2 console:** 2 instances named **ASG-Server**, in ap-south-1a and ap-south-1b.
2. **Auto scaling test:** terminate one instance. After a few minutes the ASG creates a new one, so there are 2 again.
3. **S3 console:** bucket **shubham-day07**.

Clean up:

```sh
terraform destroy
```

---

## 4. Problems I faced and fixes

### a) `The key pair 'terraform-user' does not exist`

```
Error: creating Auto Scaling Group: ... ValidationError: You must use a valid
fully-formed launch template. The key pair 'terraform-user' does not exist
```

The launch template had `key_name = "terraform-user"`, but that key pair does not exist in the AWS account. Fix: removed `key_name` from the template. With a key name, it must be a key pair that exists in the same account and region.

### b) The error stayed after removing the key: launch template versions

Even after removing `key_name`, the ASG still failed with the same error.

- Changing a launch template does **not** edit it. AWS creates a **new version** (v1 → v2), and the old version stays.
- Without `version` in the `launch_template` block, the ASG uses the template's **default version (v1)**, which still had the wrong key.

Fix: tell the ASG to always use the newest version:

```hcl
launch_template {
  id      = aws_launch_template.shubham_asg.id
  version = aws_launch_template.shubham_asg.latest_version
}
```

After this the ASG used v2 and was created successfully.

---

## Quick revision

- ASG = keeps `min` / `desired` / `max` instances running and replaces lost ones.
- Launch template = blueprint of each instance. The ASG cannot work without it.
- Every template change creates a new version, so set `version = ...latest_version` in the ASG.
- A `key_name` must exist in the same AWS account and region.
