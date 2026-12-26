output "ec2_public_ip" {
  value = aws_instance.shubham_ec2_vm.public_ip
}

output "ec2_private_ip" {
  value = aws_instance.shubham_ec2_vm.private_ip
}

output "ec2_subnet_id" {
  value = aws_instance.shubham_ec2_vm.subnet_id
}
