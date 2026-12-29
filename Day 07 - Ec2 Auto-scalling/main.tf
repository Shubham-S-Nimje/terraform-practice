module "my_asg" {
  source = "./modules/asg"
}

module "my_s3" {
  source = "./modules/s3"
}
