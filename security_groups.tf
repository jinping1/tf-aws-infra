# Application Security Group for EC2 instances
resource "aws_security_group" "application" {
  name        = "${var.project_name}-app-sg-${var.environment}"
  description = "Security group for web application EC2 instances"
  vpc_id      = aws_vpc.main.id


  #  Allow SSH access only from within the VPC (or your bastion host range)
  ingress {
    description = "SSH internal access only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"] # 或者换成你的私有子网范围
  }

  #  Allow HTTP/HTTPS ONLY from the Load Balancer security group
  ingress {
    description     = "Allow HTTP traffic from Load Balancer"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.lb_sg.id] # 引用 ALB SG
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-app-sg-${var.environment}"
    Environment = var.environment
    Project     = var.project_name
  }
}

# =========================================
# Database Security Group
# =========================================

resource "aws_security_group" "db_sg" {
  name        = "db-sg"
  description = "Allow MySQL traffic from App SG only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description    = "Allow MySQL access from App SG"
    from_port      = 3306
    to_port        = 3306
    protocol       = "tcp"
    security_groups = [aws_security_group.application.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "db-sg"
  }
}

# ===============================
# Load Balancer Security Group
# ===============================
resource "aws_security_group" "lb_sg" {
  name        = "csye6225-lb-sg"
  description = "Allow HTTP/HTTPS access to the Load Balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "csye6225-lb-sg"
  }
}
