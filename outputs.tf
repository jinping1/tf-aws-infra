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

output "ec2_public_ip" {
  value       = aws_instance.app_server.public_ip
  description = "Public IP of EC2 instance"
}

output "application_url" {
  value       = "http://${aws_instance.app_server.public_ip}:8080"
  description = "Application URL"
}

output "health_check_url" {
  value       = "http://${aws_instance.app_server.public_ip}:8080/healthz"
  description = "Health check endpoint URL"
}