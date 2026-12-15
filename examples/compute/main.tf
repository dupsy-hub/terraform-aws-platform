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
      Example   = "compute"
      ManagedBy = "terraform"
    }, var.tags)
  }
}

# 1. The network.
module "vpc" {
  source = "../../modules/vpc"

  name                    = var.name
  single_nat_gateway      = true
  flow_log_retention_days = 7

  tags = var.tags
}

# 2. Alarm notifications.
module "observability" {
  source = "../../modules/observability"

  name                     = var.name
  kms_deletion_window_days = 7
  alarm_emails             = var.alarm_emails

  tags = var.tags
}

# 3. Servers behind a load balancer, in the network above, with alarms sent
#    to the topic above.
module "compute" {
  source = "../../modules/compute"

  name               = var.name
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  instance_type    = "t3.micro"
  min_size         = 2
  desired_capacity = 2
  max_size         = 4

  create_alarms   = true
  alarm_topic_arn = module.observability.alarm_topic_arn

  tags = var.tags
}
