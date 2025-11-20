# Data source to find the latest custom AMI
#data "aws_ami" "custom_ami" {
#  most_recent = true
#  owners      = ["self"]

#  filter {
#    name   = "name"
#    values = ["csye6225-spring-boot-*"]
#  }

# filter {
#    name   = "state"
#    values = ["available"]
#  }
#}


# ===============================
# Launch Template
# ===============================
resource "aws_launch_template" "csye6225_lt" {
  name_prefix   = "csye6225_lt_"
  image_id      = var.custom_ami_id
  instance_type = var.instance_type
  key_name      = var.environment == "demo" ? "csye6225-demo-key" : "csye6225-dev-key"

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      delete_on_termination = true
      volume_size           = 20
      volume_type           = "gp3"
      encrypted             = true
      kms_key_id            = aws_kms_key.ec2.arn   # 使用 EC2 的 KMS key
    }
  }

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.application.id]
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    db_host         = aws_db_instance.csye6225_db.address
    db_name         = "csye6225"
    db_user         = "csye6225"
    db_secret_id   = aws_secretsmanager_secret.db_password_secret.id
    s3_bucket_name = aws_s3_bucket.private_bucket.id 
    aws_region = var.region 
    environment = var.environment
  }))

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "csye6225-webapp-instance"
    }
  }
}


# =========================================
# CloudWatch Log Group
# =========================================
resource "aws_cloudwatch_log_group" "app_logs" {
  name              = "/aws/ec2/csye6225-webapp"
  retention_in_days = 7

  tags = {
    Name        = "CSYE6225-App-Logs"
    Environment = var.environment
    Project     = var.project_name
  }
}

# ===============================
# Auto Scaling Group
# ===============================
resource "aws_autoscaling_group" "csye6225_asg" {
  name                      = "csye6225_asg"
  min_size                  = 3
  max_size                  = 5
  desired_capacity          = 3
  default_cooldown          = 60 
  health_check_type         = "EC2"
  vpc_zone_identifier       = aws_subnet.public[*].id
  launch_template {
    id      = aws_launch_template.csye6225_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "csye6225-webapp-asg"
    propagate_at_launch = true
  }

  target_group_arns = [aws_lb_target_group.webapp_tg.arn]
}

# ===============================
# Auto Scaling Policies
# ===============================
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "scale-up"
  autoscaling_group_name = aws_autoscaling_group.csye6225_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 60
  policy_type            = "SimpleScaling"
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "scale-down"
  autoscaling_group_name = aws_autoscaling_group.csye6225_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 60
  policy_type            = "SimpleScaling"
}

# =======================================
# CloudWatch Alarms
# =======================================

# CPU > 5% => scale up
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${var.project_name}-cpu-high-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 5
  alarm_description   = "Scale up when CPU > 5% for 2 minutes"
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.csye6225_asg.name
  }
  alarm_actions = [aws_autoscaling_policy.scale_up.arn]
}

# CPU < 3% => scale down
resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "${var.project_name}-cpu-low-${var.environment}"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 3
  alarm_description   = "Scale down when CPU < 3% for 2 minutes"
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.csye6225_asg.name
  }
  alarm_actions = [aws_autoscaling_policy.scale_down.arn]
}