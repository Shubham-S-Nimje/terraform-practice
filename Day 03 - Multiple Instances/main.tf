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
