# Day 01 - Create an EC2 instance using Terraform

provider "aws" {
  region = "ap-south-1"

  # Never hard-code access_key / secret_key here.
  # Terraform automatically picks credentials from `aws configure`
  # (~/.aws/credentials) or from the environment variables
  # AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY.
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
