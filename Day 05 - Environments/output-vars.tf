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
