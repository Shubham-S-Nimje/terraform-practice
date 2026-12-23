provider "aws" {
  region = "ap-south-1"

  # Never hard-code access_key / secret_key here.
  # Terraform automatically picks credentials from `aws configure`
  # (~/.aws/credentials) or from the environment variables
  # AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY.
}
