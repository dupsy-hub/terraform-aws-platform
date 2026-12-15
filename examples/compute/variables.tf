variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "compute-example"
}

variable "alarm_emails" {
  description = "Email addresses to notify when an alarm fires. Empty by default so the example sends nothing."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags for every resource. The tests use this to label what they create."
  type        = map(string)
  default     = {}
}
