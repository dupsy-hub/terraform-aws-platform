variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "vpc-example"
}

variable "tags" {
  description = "Extra tags for every resource. The tests use this to label what they create."
  type        = map(string)
  default     = {}
}
