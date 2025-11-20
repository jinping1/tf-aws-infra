terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = var.region
  profile = var.environment  # 使用 dev 或 demo profile
}

variable "webapp_role_arn" {
  description = "IAM role ARN of your web app (EC2) allowed to publish to SNS topic."
  type        = string
  default     = "arn:aws:iam::521538197195:role/ec2-role-csye6225"
}

resource "random_password" "db_password" {
  length  = 16
  special = true
}