# Data source to find the latest custom AMI
data "aws_ami" "custom_ami" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["csye6225-spring-boot-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# IAM Role for SSM
resource "aws_iam_role" "ssm_role" {
  name = "ssm-role-${var.environment}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

# Attach SSM policy to role
resource "aws_iam_role_policy_attachment" "ssm_attach" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance profile
resource "aws_iam_instance_profile" "ssm_profile" {
  name = "ssm-instance-profile-${var.environment}"
  role = aws_iam_role.ssm_role.name
}

# EC2 Instance
resource "aws_instance" "app_server" {
  ami           = var.custom_ami_id != "" ? var.custom_ami_id : data.aws_ami.custom_ami.id
  instance_type = var.instance_type
  
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.application.id]
  associate_public_ip_address = true
  
 
  key_name = "csye6225-dev-key"
  
  iam_instance_profile = aws_iam_instance_profile.ssm_profile.name
  disable_api_termination = false
  
  root_block_device {
    volume_size           = 25
    volume_type           = "gp2"
    delete_on_termination = true
  }

  user_data = <<-EOF
    #!/bin/bash
    # Fix the application to listen on all interfaces
    echo "SERVER_ADDRESS=0.0.0.0" >> /etc/environment
    sudo systemctl restart springbootjdbc
    sudo systemctl status springbootjdbc
  EOF

  tags = {
    Name        = "${var.project_name}-app-server-${var.environment}"
    Environment = var.environment
    Project     = var.project_name
    AMI_ID      = var.custom_ami_id != "" ? var.custom_ami_id : data.aws_ami.custom_ami.id
  }

  lifecycle {
    create_before_destroy = true
  }
}