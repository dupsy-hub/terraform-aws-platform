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
      Example   = "ecs-service"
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

# 2. An encrypted log group for the container, and the alarm topic.
module "observability" {
  source = "../../modules/observability"

  name                     = var.name
  kms_deletion_window_days = 7
  alarm_emails             = var.alarm_emails

  log_groups = {
    app = { retention_days = 7 }
  }

  tags = var.tags
}

# 3. Containers behind a load balancer, logging to the encrypted log group
#    above and alarming to the topic above.
module "ecs_service" {
  source = "../../modules/ecs-service"

  name               = var.name
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  container_image = "public.ecr.aws/nginx/nginx:stable-alpine"
  container_port  = 80

  desired_count = 2
  min_count     = 2
  max_count     = 4

  create_log_group = false
  log_group_name   = module.observability.log_group_names["app"]

  create_alarms   = true
  alarm_topic_arn = module.observability.alarm_topic_arn

  tags = var.tags
}
