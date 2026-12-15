output "plan_role_arn" {
  description = "ARN of the plan role. Store it as the AWS_PLAN_ROLE_ARN repository variable."
  value       = aws_iam_role.plan.arn
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider the role trusts."
  value       = local.oidc_provider_arn
}

output "test_role_arn" {
  description = "ARN of the test role. Store it as the AWS_TEST_ROLE_ARN repository variable."
  value       = aws_iam_role.test.arn
}
