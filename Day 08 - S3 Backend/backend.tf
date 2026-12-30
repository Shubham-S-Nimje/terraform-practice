terraform {
  backend "s3" {
    bucket       = "shubham-terraform-backend-day08"
    key          = "day08/terraform.tfstate"
    region       = "ap-south-1"
    use_lockfile = true
  }
}
