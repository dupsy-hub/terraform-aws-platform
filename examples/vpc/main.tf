terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = merge({
      Project   = "terraform-aws-platform"
      Example   = "vpc"
      ManagedBy = "terraform"
    }, var.tags)
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name       = var.name
  cidr_block = "10.0.0.0/16"
  az_count   = 2

  # One NAT gateway keeps the example cheap.
  single_nat_gateway = true

  flow_log_retention_days = 7

  tags = var.tags
}
