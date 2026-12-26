# Root outputs read the child modules' outputs:
# module.<module_name>.<output_name>

output "ec2_vm_public_ip" {
  value = module.my_ec2.ec2_public_ip
}

output "ec2_vm_private_ip" {
  value = module.my_ec2.ec2_private_ip
}

output "s3_bucket_name" {
  value = module.my_s3.bucket_name
}

output "s3_bucket_arn" {
  value = module.my_s3.bucket_arn
}
