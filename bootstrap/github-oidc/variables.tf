variable "region" {
  description = "AWS region for the provider. IAM is global, so this only sets where API calls go."
  type        = string
  default     = "us-east-1"
}

variable "github_repository" {
  description = "Repository allowed to use the plan role, as owner/name."
  type        = string
  default     = "dupsy-hub/terraform-aws-platform"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false when the account already has one (AWS allows only one per URL)."
  type        = bool
  default     = true
}
