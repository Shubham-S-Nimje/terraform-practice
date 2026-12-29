resource "aws_launch_template" "shubham_asg" {
  image_id      = var.ami
  instance_type = var.instance_type
}

resource "aws_autoscaling_group" "shubham_asg" {
  min_size           = 1
  desired_capacity   = 2
  max_size           = 3
  availability_zones = ["ap-south-1a", "ap-south-1b"]

  launch_template {
    id      = aws_launch_template.shubham_asg.id
    version = aws_launch_template.shubham_asg.latest_version
  }

  tag {
    key                 = "Name"
    value               = "ASG-Server"
    propagate_at_launch = true
  }
}
