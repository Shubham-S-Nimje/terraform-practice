output "ec2_vm_public_ip" {
  value = aws_instance.shubham_ec2_vm.public_ip
}

output "ec2_private_ip" {
  value = aws_instance.shubham_ec2_vm.private_ip
}

output "ec2_subnet_id" {
  value = aws_instance.shubham_ec2_vm.subnet_id
}

# Selected attributes only. Outputting the whole resource object
# (value = aws_instance.shubham_ec2_vm) triggers a deprecation warning
# for network_interface in AWS provider v6.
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
