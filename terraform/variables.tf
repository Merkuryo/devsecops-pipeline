variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "staging"
  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Environment must be staging or production."
  }
}

variable "project_name" {
  description = "Project name used as resource prefix"
  type        = string
  default     = "devsecops-demo"
}

variable "vpc_id" {
  description = "VPC ID for security group"
  type        = string
  default     = "vpc-00000000"
}
