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

variable "github_oidc_subject_prefix" {
  description = <<-EOT
    Start of the OIDC subject claim GitHub sends for this repository. Newer
    repositories use the immutable format, which includes the owner and
    repository IDs so a deleted or renamed repo cannot be re-created to
    take over the role. Look it up with:
    gh api repos/OWNER/REPO/actions/oidc/customization/sub --jq .sub_claim_prefix
  EOT
  type        = string
  default     = "repo:dupsy-hub@106795442/terraform-aws-platform@1492474164"

  validation {
    condition     = startswith(var.github_oidc_subject_prefix, "repo:")
    error_message = "github_oidc_subject_prefix must start with \"repo:\"."
  }
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false when the account already has one (AWS allows only one per URL)."
  type        = bool
  default     = true
}

variable "test_environment" {
  description = "GitHub environment whose jobs may assume the test role."
  type        = string
  default     = "aws-test"
}

variable "test_name_prefix" {
  description = "Name prefix of the IAM roles the tests create. Must match uniqueName() in test/helpers_test.go."
  type        = string
  default     = "tt-"
}
