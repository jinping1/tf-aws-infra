# =========================================
# RDS Parameter Group, Subnet Group, Instance
# =========================================

# Parameter group for MySQL 8.0
resource "aws_db_parameter_group" "csye6225_pg" {
  name        = "csye6225-pg"
  family      = "mysql8.0"
  description = "Custom parameter group for MySQL 8.0"
}

# Subnet group for RDS (private subnets)
resource "aws_db_subnet_group" "csye6225_subnet_group" {
  name       = "csye6225-subnet-group"
  subnet_ids = [aws_subnet.private[0].id, aws_subnet.private[1].id]

  tags = {
    Name = "csye6225-subnet-group"
  }
}

# RDS instance
resource "aws_db_instance" "csye6225_db" {
  identifier              = "csye6225"
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  storage_encrypted = true               # 新增
  kms_key_id        = aws_kms_key.rds.arn  # 新增
  allocated_storage       = 20
  username                = "csye6225"
  password                = var.db_password
  db_name                 = "csye6225"
  multi_az                = false
  publicly_accessible     = false
  skip_final_snapshot     = true

  db_subnet_group_name    = aws_db_subnet_group.csye6225_subnet_group.name
  vpc_security_group_ids  = [aws_security_group.db_sg.id]
  parameter_group_name    = aws_db_parameter_group.csye6225_pg.name

  tags = {
    Name = "csye6225-db"
  }
}
