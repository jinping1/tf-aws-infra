variable "region" {
  description = "AWS region"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g., dev or demo)"
  type        = string
}

variable "project_name" {
  description = "Project name for tagging"
  type        = string
  default     = "csye6225"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "availability_zones" {
  description = "Availability zones for subnets"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}


variable "instance_type" {
  type        = string
  default     = "t3.micro"
  description = "EC2 instance type"
}

variable "custom_ami_id" {
  type        = string
  default     = ""
  description = "Custom AMI ID. If empty, will use the latest custom AMI"
}
variable "db_password" {
  description = "Password for RDS master user"
  type        = string
  sensitive   = true
}