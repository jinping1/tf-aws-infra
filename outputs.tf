output "vpc_id" {
  value       = aws_vpc.main.id
  description = "VPC ID"
}

output "public_subnet_ids" {
  value       = aws_subnet.public[*].id
  description = "List of public subnet IDs"
}

output "private_subnet_ids" {
  value       = aws_subnet.private[*].id
  description = "List of private subnet IDs"
}

output "internet_gateway_id" {
  value       = aws_internet_gateway.main.id
  description = "Internet Gateway ID"
}

output "public_route_table_id" {
  value       = aws_route_table.public.id
  description = "Public route table ID"
}

output "private_route_table_id" {
  value       = aws_route_table.private.id
  description = "Private route table ID"
}





output "s3_bucket_name" {
  description = "Name of the private S3 bucket"
  value       = aws_s3_bucket.private_bucket.bucket
}

output "s3_bucket_arn" {
  description = "ARN of the private S3 bucket"
  value       = aws_s3_bucket.private_bucket.arn
}

# --- RDS Instance Info ---
output "rds_endpoint" {
  description = "RDS endpoint (hostname)"
  value       = aws_db_instance.csye6225_db.address
}

output "rds_db_name" {
  description = "Database name in RDS instance"
  value       = aws_db_instance.csye6225_db.db_name
}

output "rds_username" {
  description = "RDS master username"
  value       = aws_db_instance.csye6225_db.username
  sensitive   = true
}

# --- IAM Role & Instance Profile ---
output "ec2_iam_role_name" {
  description = "Name of IAM role attached to EC2"
  value       = aws_iam_role.ec2_role.name
}

output "ec2_instance_profile" {
  description = "Instance profile name for EC2"
  value       = aws_iam_instance_profile.ec2_profile.name
}



# --- Security Groups ---
output "app_security_group_id" {
  description = "ID of the Application Security Group"
  value       = aws_security_group.application.id
}

output "db_security_group_id" {
  description = "ID of the Database Security Group"
  value       = aws_security_group.db_sg.id
}

output "cloudwatch_log_group" {
  description = "CloudWatch Log Group name"
  value       = aws_cloudwatch_log_group.app_logs.name
}

output "metrics_namespace" {
  description = "CloudWatch Metrics Namespace"
  value       = "CSYE6225/WebApp"
}

output "statsd_endpoint" {
  description = "StatsD endpoint for application metrics"
  value       = "localhost:8125"
}


output "asg_name" {
  value = aws_autoscaling_group.csye6225_asg.name
}

# =========================================
# Outputs for Load Balancer + Auto Scaling
# =========================================

output "load_balancer_dns" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.webapp_lb.dns_name
}

output "application_url" {
  description = "Application URL via Load Balancer"
  value       = "http://${aws_lb.webapp_lb.dns_name}"
}

output "health_check_url" {
  description = "Health check endpoint via Load Balancer"
  value       = "http://${aws_lb.webapp_lb.dns_name}/healthz"
}

output "autoscaling_group_name" {
  description = "Auto Scaling Group name"
  value       = aws_autoscaling_group.csye6225_asg.name
}

output "launch_template_name" {
  description = "Launch Template name"
  value       = aws_launch_template.csye6225_lt.name
}

output "kms_ec2_key_arn" {
  description = "KMS key ARN for EC2 encryption"
  value       = aws_kms_key.ec2.arn
}

output "kms_rds_key_arn" {
  description = "KMS key ARN for RDS encryption"
  value       = aws_kms_key.rds.arn
}

output "kms_s3_key_arn" {
  description = "KMS key ARN for S3 bucket encryption"
  value       = aws_kms_key.s3.arn
}

output "kms_secrets_key_arn" {
  description = "KMS key ARN for Secrets Manager encryption"
  value       = aws_kms_key.secrets.arn
}
