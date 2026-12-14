variable "name" {
  description = "Name prefix for every resource, for example \"demo\"."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,24}$", var.name))
    error_message = "name must be 1 to 24 characters (load balancer names are short): lowercase letters, numbers and hyphens."
  }
}

# ---------------------------------------------------------------------------
# Network (usually outputs of the vpc module)
# ---------------------------------------------------------------------------

variable "vpc_id" {
  description = "ID of the VPC to deploy into."
  type        = string
}

variable "public_subnet_ids" {
  description = "Subnets for the load balancer. At least 2, in different availability zones."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "A load balancer needs at least 2 subnets in different availability zones."
  }
}

variable "private_subnet_ids" {
  description = "Subnets for the containers. They need outbound internet through a NAT gateway to pull images and send logs."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 1
    error_message = "Give at least one private subnet."
  }
}

variable "allowed_cidr_blocks" {
  description = "IPv4 ranges allowed to reach the load balancer. The default is the whole internet, as for a public website."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---------------------------------------------------------------------------
# Container
# ---------------------------------------------------------------------------

variable "container_image" {
  description = "Container image to run, ideally pinned to a version or digest."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable-alpine"
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 80
}

variable "cpu" {
  description = "CPU units for each task (1024 = 1 vCPU). Must be a Fargate-supported value."
  type        = number
  default     = 256

  validation {
    condition     = contains([256, 512, 1024, 2048, 4096, 8192, 16384], var.cpu)
    error_message = "cpu must be 256, 512, 1024, 2048, 4096, 8192 or 16384."
  }
}

variable "memory" {
  description = "Memory for each task, in MiB. Must suit the chosen cpu on Fargate (for 256 CPU: 512, 1024 or 2048)."
  type        = number
  default     = 512
}

variable "environment" {
  description = "Plain environment variables for the container. Do not put secrets here."
  type        = map(string)
  default     = {}
}

variable "health_check_path" {
  description = "Path the load balancer requests to decide if a container is healthy."
  type        = string
  default     = "/"
}

# ---------------------------------------------------------------------------
# Scaling
# ---------------------------------------------------------------------------

variable "desired_count" {
  description = "Containers (tasks) to start with. Scaling then adjusts it between min_count and max_count."
  type        = number
  default     = 2
}

variable "min_count" {
  description = "Fewest tasks to run."
  type        = number
  default     = 2
}

variable "max_count" {
  description = "Most tasks to run."
  type        = number
  default     = 4
}

variable "target_cpu_percent" {
  description = "Average CPU the service aims for: it adds tasks above this and removes them below it."
  type        = number
  default     = 50

  validation {
    condition     = var.target_cpu_percent > 0 && var.target_cpu_percent < 100
    error_message = "target_cpu_percent must be between 1 and 99."
  }
}

# ---------------------------------------------------------------------------
# Logs
# ---------------------------------------------------------------------------

variable "create_log_group" {
  description = "Create a log group for the container. Set false to send logs to an existing one in log_group_name, such as one from the observability module."
  type        = bool
  default     = true
}

variable "log_group_name" {
  description = "Existing log group for the container logs, used when create_log_group is false."
  type        = string
  default     = null

  validation {
    condition     = var.create_log_group || var.log_group_name != null
    error_message = "Set log_group_name when create_log_group is false."
  }
}

variable "log_retention_days" {
  description = "Retention for the log groups this module creates (container logs and Container Insights)."
  type        = number
  default     = 30
}

variable "container_insights" {
  description = "Turn on CloudWatch Container Insights for the cluster (CPU, memory and network metrics per task). Adds a small CloudWatch cost."
  type        = bool
  default     = true
}

# ---------------------------------------------------------------------------
# HTTPS and alarms
# ---------------------------------------------------------------------------

variable "certificate_arn" {
  description = "ACM certificate ARN. When set, the load balancer serves HTTPS on 443 and redirects HTTP to it. When null, it serves plain HTTP (fine for demos, not for production)."
  type        = string
  default     = null
}

variable "create_alarms" {
  description = "Create alarms for server errors and unhealthy containers. Needs alarm_topic_arn."
  type        = bool
  default     = false
}

variable "alarm_topic_arn" {
  description = "SNS topic the alarms notify, for example the observability module's alarm_topic_arn."
  type        = string
  default     = null

  validation {
    condition     = !var.create_alarms || var.alarm_topic_arn != null
    error_message = "Set alarm_topic_arn when create_alarms is true."
  }
}

variable "tags" {
  description = "Extra tags to add to every resource."
  type        = map(string)
  default     = {}
}
