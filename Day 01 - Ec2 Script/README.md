# Day 01: Terraform Basics and Your First EC2 Instance

**Author:** Shubham Nimje

## What I learned today

- What Terraform is and why we use it
- Terraform vs CloudFormation
- Installing Terraform on Windows
- The Terraform workflow: init → fmt → validate → plan → apply → destroy
- Writing a first Terraform script to create an EC2 instance on AWS

---

## 1. What is Terraform?

- Terraform is an **Infrastructure as Code (IaC)** tool developed by **HashiCorp**.
- It is used to create (provision) infrastructure in a cloud platform by writing code instead of clicking in the console.
- It works with almost every cloud platform (AWS, Azure, GCP and more).
- Scripts are written in **HCL** (HashiCorp Configuration Language) and saved in files with the `.tf` extension.
- Terraform can be installed on many operating systems, such as Windows, Linux and macOS.

### Ways to create resources in AWS

![Ways to provision AWS resources](screenshots/01-ways-to-provision-aws.png)

| Method | Type | Notes |
|---|---|---|
| Web Console | Manual | Clicking in the AWS UI |
| AWS CLI | Commands | Run commands from a terminal |
| AWS SDK | Code | Call AWS from application code |
| CloudFormation | IaC | AWS only, written in JSON or YAML |
| **Terraform** | IaC | Any cloud, written in HCL |

## 2. Terraform vs CloudFormation

| Terraform | CloudFormation |
|---|---|
| Built by HashiCorp | Built by AWS |
| Works with all major cloud platforms | Works only with AWS |
| Uses HCL | Uses JSON or YAML |

## 3. Installing Terraform on Windows

1. Download Terraform for Windows from the official HashiCorp site and extract the zip file. You will see a `terraform.exe` file.
2. Add the folder that contains `terraform.exe` to the **Path** in *System Environment Variables*.
3. Open a new command prompt and check the installation:
   ```sh
   terraform -v
   ```
4. Install **VS Code** to write Terraform scripts: https://code.visualstudio.com/download
   (The *HashiCorp Terraform* extension adds syntax highlighting and autocomplete.)

## 4. Terraform architecture and workflow

![Terraform architecture](screenshots/02-terraform-architecture.png)

```
.tf script → init → (fmt, validate) → plan → apply → .tfstate → destroy
```

| Command | What it does |
|---|---|
| `terraform init` | Initializes the folder and downloads the provider plugins (for example AWS) into `.terraform/` |
| `terraform fmt` | Formats the script (indentation and alignment). Optional |
| `terraform validate` | Checks that the script syntax is valid. Optional |
| `terraform plan` | Shows the execution plan: what will be created, changed or deleted |
| `terraform apply` | Creates the real resources in the cloud based on the plan |
| `terraform destroy` | Deletes all resources created by the script |

Add `--auto-approve` to `apply` or `destroy` to skip the `yes` confirmation prompt:

```sh
terraform apply --auto-approve
terraform destroy --auto-approve
```

### Files Terraform creates

| File / folder | Purpose |
|---|---|
| `.terraform/` | Downloaded provider plugins (not pushed to Git) |
| `.terraform.lock.hcl` | Locks the provider plugin version so everyone uses the same one (pushed to Git) |
| `terraform.tfstate` | Tracks the resources Terraform has created. It contains real resource details, so it is **not** pushed to Git |

Terraform AWS provider documentation: https://registry.terraform.io/providers/hashicorp/aws/latest/docs

---

## 5. Hands-on: create an EC2 instance

Script: [main.tf](main.tf)

```hcl
provider "aws" {
  region = "ap-south-1"
}

resource "aws_instance" "shubham_linux_vm" {
  ami             = "ami-0960c2f9139091f16"
  instance_type   = "t3.micro"
  key_name        = "shubhamdrive"
  security_groups = ["default"]

  tags = {
    Name = "LinuxVM"
  }
}
```

### Script explained

- `provider "aws"` tells Terraform to work with AWS in the Mumbai region (`ap-south-1`).
- `resource "aws_instance" "shubham_linux_vm"`: the resource type is `aws_instance` (EC2) and `shubham_linux_vm` is the name I use inside Terraform.
- `ami`: the Amazon Machine Image (OS image) used for the VM.
- `instance_type`: the size of the VM (`t3.micro`).
- `key_name`: an existing key pair in AWS, used to SSH into the VM.
- `security_groups`: the firewall rules attached to the VM.
- `tags`: the `Name` tag is the name shown in the EC2 console.

### Steps I followed

1. Set up AWS credentials once (see the security note below):
   ```sh
   aws configure
   ```
2. Go to the Day 01 folder and initialize Terraform:
   ```sh
   terraform init
   ```
3. Format and validate the script:
   ```sh
   terraform fmt
   terraform validate
   ```
4. See what will be created:
   ```sh
   terraform plan
   ```
5. Create the EC2 instance:
   ```sh
   terraform apply --auto-approve
   ```
6. Check the AWS console (EC2 → Instances, region Mumbai). The instance **LinuxVM** is running, and `terraform.tfstate` now exists in the folder.
7. Delete everything when practice is done, to avoid charges:
   ```sh
   terraform destroy --auto-approve
   ```

### Security note: never hard-code AWS keys

Do **not** write `access_key` and `secret_key` inside the `.tf` file. If the file is pushed to GitHub, the keys become public and can be misused. Use one of these instead:

- Run `aws configure` once (stores keys in `~/.aws/credentials`), or
- Set the environment variables `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`.

Terraform picks up the credentials automatically. If keys were ever exposed, deactivate them in **IAM → Users → Security credentials** and create new ones.

---

## Quick revision

- Terraform = IaC tool by HashiCorp, uses HCL, works with any cloud.
- CloudFormation = AWS only.
- Workflow: `init → fmt → validate → plan → apply → destroy`.
- `.tfstate` tracks what Terraform created; `.terraform.lock.hcl` locks provider versions.
- Keep secrets out of code.
