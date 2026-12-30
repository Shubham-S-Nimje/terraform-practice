# Terraform Practice

My day-by-day notes and hands-on scripts while learning Terraform with AWS, by Shubham Nimje.

Each day has its own folder with:
- `README.md`: notes, steps and screenshots
- `.tf` scripts used in the hands-on practice
- `screenshots/`: diagrams and screenshots for that day

## Progress

| Day | Topic |
|---|---|
| [Day 01](Day%2001%20-%20Ec2%20Script/) | Terraform introduction, installation, architecture and first EC2 instance |
| [Day 02](Day%2002%20-%20Variables/) | Input and output variables |
| [Day 03](Day%2003%20-%20Multiple%20Instances/) | Multiple EC2 instances with count and locals |
| [Day 04](Day%2004%20-%20Modules/) | Terraform modules: root and child modules (EC2 + S3) |
| [Day 05](Day%2005%20-%20Environments/) | Environments with .tfvars files, workspaces, and taint / replace |
| [Day 06](Day%2006%20-%20Terraform%20Vault/) | HashiCorp Vault: reading secrets in Terraform with AppRole |
| [Day 07](Day%2007%20-%20Ec2%20Auto-scalling/) | EC2 Auto Scaling Group and S3 bucket with modules |
| [Day 08](Day%2008%20-%20S3%20Backend/) | Terraform backend: remote state in S3 with state locking |

## Setup used

- Terraform CLI on Windows
- AWS provider, region `ap-south-1` (Mumbai)
- VS Code with the HashiCorp Terraform extension

> State files (`*.tfstate`) and the `.terraform/` folder are excluded via `.gitignore`.
