# Sample Terraform with intentional fixable issues for the pipeline demo
# Run: checkov -d . to see findings

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  # DEMO: Remote state backend not configured (Checkov will flag this)
  # backend "s3" {
  #   bucket         = "my-terraform-state"
  #   key            = "devsecops-demo/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock"
  # }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project     = "devsecops-pipeline"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# S3 bucket for app assets
resource "aws_s3_bucket" "app_assets" {
  bucket = "${var.project_name}-assets-${var.environment}"
}

resource "aws_s3_bucket_versioning" "app_assets" {
  bucket = aws_s3_bucket.app_assets.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app_assets" {
  bucket = aws_s3_bucket.app_assets.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "app_assets" {
  bucket                  = aws_s3_bucket.app_assets.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Security group - DEMO: overly permissive egress (Checkov will flag)
resource "aws_security_group" "app" {
  name_prefix = "${var.project_name}-app-"
  description = "Security group for ${var.project_name} app"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/8"]
    description = "App port from private network"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# CloudWatch log group for app logs
resource "aws_cloudwatch_log_group" "app" {
  name              = "/app/${var.project_name}/${var.environment}"
  retention_in_days = 30
  # DEMO: No KMS encryption - Checkov will suggest this
}
