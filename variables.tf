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

variable "kms_admin_arn" {
  description = "KMS 管理员的 IAM ARN（例如你自己的 IAM User 或 Admin Role）。如果留空则默认 root 账户。"
  type        = string
  default     = ""
}

variable "kms_user_arns" {
  description = <<EOT
允许使用 KMS key 进行加解密的 IAM ARN 列表。
例如：
[
  "arn:aws:iam::521538197195:role/lambda-email-role",
  "arn:aws:iam::521538197195:role/ec2-role-csye6225",
]
EOT
  type = list(string)
}

variable "kms_tags_common" {
  description = "所有 KMS Keys 共用的 tags（比如 project/env）"
  type        = map(string)
  default     = {
    project = "csye6225"
  }
}