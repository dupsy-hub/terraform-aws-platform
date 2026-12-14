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
  description = "Subnets for the servers. They need outbound internet through a NAT gateway to install packages."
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
# Servers
# ---------------------------------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type for the servers."
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI for the servers. Leave null to use the latest Amazon Linux 2023."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Script run when each server first boots. Leave null for a demo web page served by nginx."
  type        = string
  default     = null
}

variable "app_port" {
  description = "Port the application listens on inside each server."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Path the load balancer requests to decide if a server is healthy."
  type        = string
  default     = "/"
}

variable "root_volume_size_gb" {
  description = "Size of each server's encrypted root disk, in GiB."
  type        = number
  default     = 20
}

# ---------------------------------------------------------------------------
# Scaling
# ---------------------------------------------------------------------------

variable "min_size" {
  description = "Fewest servers to run."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Most servers to run."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Servers to start with. Scaling then adjusts it between min_size and max_size."
  type        = number
  default     = 2
}

variable "target_cpu_percent" {
  description = "Average CPU the auto scaling group aims for: it adds servers above this and removes them below it."
  type        = number
  default     = 50

  validation {
    condition     = var.target_cpu_percent > 0 && var.target_cpu_percent < 100
    error_message = "target_cpu_percent must be between 1 and 99."
  }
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
  description = "Create alarms for server errors and unhealthy servers. Needs alarm_topic_arn."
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
