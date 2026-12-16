# Changelog

All notable changes to this project are recorded here. Versions follow
[semantic versioning](https://semver.org).

## [1.0.0] - 2026-12-16

First stable release.

### Modules

- `vpc`: VPC across 2 or 3 availability zones with public and private
  subnets, one NAT gateway per zone or a single shared one, and VPC flow logs
  to CloudWatch (optionally encrypted with your own KMS key).
- `observability`: CloudWatch log groups encrypted with a customer-managed
  KMS key, with set retention; metric alarms and an SNS topic for
  notifications.
- `compute`: launch template (IMDSv2 required, encrypted volumes), auto
  scaling group in private subnets, application load balancer, and alarms.
- `ecs-service`: ECS cluster and Fargate service behind an application load
  balancer, with Container Insights, health checks and logging.

### Tooling

- An example stack for every module.
- Pre-commit hooks: fmt, validate, tflint, trivy, gitleaks, terraform-docs.
- CI on every pull request: the same checks plus `terraform plan` through
  GitHub OIDC with a read-only role.
- Terratest suite for all four examples, run on demand and every Monday
  with a separate test role.
- Nightly cleanup of leftover test resources with cloud-nuke.

[1.0.0]: https://github.com/dupsy-hub/terraform-aws-platform/releases/tag/v1.0.0
