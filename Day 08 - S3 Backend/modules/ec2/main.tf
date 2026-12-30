resource "aws_instance" "shubham_vm" {
  ami           = var.ami
  instance_type = var.instance_type

  tags = {
    Name = "Backend-Demo-Server"
  }
}
