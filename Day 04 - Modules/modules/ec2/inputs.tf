variable "ami" {
  description = "Amazon Machine Image (AMI) id"
  type        = string
  default     = "ami-0960c2f9139091f16"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair used for SSH"
  type        = string
  default     = "shubhamdrive"
}
