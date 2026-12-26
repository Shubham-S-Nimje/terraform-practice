# Variables are only declared here (no default values).
# The values come from the environment's .tfvars file:
#   terraform apply --var-file=inputs-dev.tfvars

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
