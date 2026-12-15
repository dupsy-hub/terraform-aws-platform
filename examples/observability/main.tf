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
      Example   = "observability"
      ManagedBy = "terraform"
    }, var.tags)
  }
}

module "observability" {
  source = "../../modules/observability"

  name = var.name

  # Shortest wait allowed, so an example key is gone a week after destroy.
  kms_deletion_window_days = 7

  log_groups = {
    app   = { retention_days = 7 }
    audit = { retention_days = 30 }
  }

  alarm_emails = var.alarm_emails

  alarms = {
    # Fires if the app log group suddenly receives an unusual amount of logs,
    # often a sign of an error loop.
    app-log-flood = {
      description = "More than 10,000 log events reached the app log group in 5 minutes."
      namespace   = "AWS/Logs"
      metric_name = "IncomingLogEvents"
      dimensions  = { LogGroupName = "/${var.name}/app" }
      statistic   = "Sum"
      period      = 300
      threshold   = 10000
    }
  }

  tags = var.tags
}
