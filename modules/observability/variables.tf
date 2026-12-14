variable "name" {
  description = "Name prefix for every resource, for example \"demo\". Log groups are named /<name>/<key>."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,32}$", var.name))
    error_message = "name must be 1 to 32 characters: lowercase letters, numbers and hyphens."
  }
}

# ---------------------------------------------------------------------------
# Encryption
# ---------------------------------------------------------------------------

variable "create_kms_key" {
  description = "Create a customer managed KMS key for log groups and the alarm topic. Set false to pass your own key in kms_key_arn."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of an existing KMS key to use when create_kms_key is false. Its key policy must allow CloudWatch Logs and CloudWatch alarms to use it."
  type        = string
  default     = null
}

variable "kms_deletion_window_days" {
  description = "Days AWS waits before deleting the key after it is destroyed (7 to 30). Gives time to cancel a mistake."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_deletion_window_days >= 7 && var.kms_deletion_window_days <= 30
    error_message = "kms_deletion_window_days must be between 7 and 30."
  }
}

# ---------------------------------------------------------------------------
# Log groups
# ---------------------------------------------------------------------------

variable "log_groups" {
  description = <<-EOT
    Log groups to create, keyed by a short name. Each becomes /<name>/<key>.
    Example: { app = {}, audit = { retention_days = 365 } }
  EOT
  type = map(object({
    retention_days = optional(number, 30)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.log_groups) : can(regex("^[a-z0-9-]{1,64}$", k))])
    error_message = "log_groups keys must be lowercase letters, numbers and hyphens."
  }

  validation {
    condition = alltrue([
      for g in values(var.log_groups) :
      contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], g.retention_days)
    ])
    error_message = "retention_days must be a value CloudWatch accepts, for example 7, 30 or 90."
  }
}

# ---------------------------------------------------------------------------
# Alarms and notifications
# ---------------------------------------------------------------------------

variable "alarm_emails" {
  description = "Email addresses to notify when an alarm fires. Each address gets a confirmation email from AWS first."
  type        = list(string)
  default     = []
}

variable "alarms" {
  description = <<-EOT
    CloudWatch metric alarms, keyed by a short name. Every alarm notifies the
    module's SNS topic when it fires and when it recovers.
  EOT
  type = map(object({
    description         = string
    namespace           = string
    metric_name         = string
    dimensions          = optional(map(string), {})
    statistic           = optional(string, "Sum")
    period              = optional(number, 300)
    evaluation_periods  = optional(number, 1)
    threshold           = number
    comparison_operator = optional(string, "GreaterThanThreshold")
    treat_missing_data  = optional(string, "notBreaching")
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in values(var.alarms) :
      contains(["SampleCount", "Average", "Sum", "Minimum", "Maximum"], a.statistic)
    ])
    error_message = "statistic must be SampleCount, Average, Sum, Minimum or Maximum."
  }

  validation {
    condition = alltrue([
      for a in values(var.alarms) :
      contains(["missing", "ignore", "breaching", "notBreaching"], a.treat_missing_data)
    ])
    error_message = "treat_missing_data must be missing, ignore, breaching or notBreaching."
  }
}

variable "tags" {
  description = "Extra tags to add to every resource."
  type        = map(string)
  default     = {}
}
