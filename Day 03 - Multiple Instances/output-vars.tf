# count is set on aws_instance.shubham_ec2_vm, so it is a list of instances.
# Use [*] (splat) to get one attribute from every instance.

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
