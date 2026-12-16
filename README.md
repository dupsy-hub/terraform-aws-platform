# terraform-aws-platform

[![ci](https://github.com/dupsy-hub/terraform-aws-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/dupsy-hub/terraform-aws-platform/actions/workflows/ci.yml)
[![terratest](https://github.com/dupsy-hub/terraform-aws-platform/actions/workflows/terratest.yml/badge.svg)](https://github.com/dupsy-hub/terraform-aws-platform/actions/workflows/terratest.yml)
[![release](https://img.shields.io/github/v/release/dupsy-hub/terraform-aws-platform)](https://github.com/dupsy-hub/terraform-aws-platform/releases)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

Reusable, tested Terraform modules for building a small AWS platform:
networking, compute, containers and observability.

Every module ships with a working example, automated tests and generated
documentation. CI uses GitHub OIDC, so no long-lived AWS keys are stored
anywhere.

## Modules

| Module | What it creates |
| --- | --- |
| [`vpc`](modules/vpc) | VPC with public and private subnets, NAT gateway and flow logs |
| [`compute`](modules/compute) | Launch template, auto scaling group and application load balancer |
| [`ecs-service`](modules/ecs-service) | Container service on ECS Fargate behind a load balancer |
| [`observability`](modules/observability) | KMS-encrypted CloudWatch log groups with retention, and alarms |

## Usage

Pin a release tag when you call a module from your own code:

```hcl
module "vpc" {
  source = "git::https://github.com/dupsy-hub/terraform-aws-platform.git//modules/vpc?ref=v1.0.0"

  name       = "demo"
  cidr_block = "10.0.0.0/16"
  az_count   = 2
}
```

Each module's README lists its inputs and outputs. Releases follow
[semantic versioning](https://semver.org); see the [changelog](CHANGELOG.md).

## Quick start

Requirements: Terraform 1.9 or later, and AWS credentials for a sandbox
account (for example from `aws login`).

```bash
git clone https://github.com/dupsy-hub/terraform-aws-platform.git
cd terraform-aws-platform/examples/vpc
terraform init
terraform apply
# when you are done:
terraform destroy
```

The examples create billable resources (a NAT gateway and a load balancer).
Destroy them when you finish.

## Repository layout

```text
modules/         one folder per reusable module
examples/        one working stack per module
test/            Terratest suites (Go)
docs/decisions/  short records of design decisions
```

## Development

Install the tools: Terraform, tflint, trivy, terraform-docs, Go and
pre-commit. Then:

```bash
make init    # install pre-commit hooks and tflint plugins
make check   # format check, validate, lint and security scan (free)
make docs    # regenerate module READMEs
make test    # Terratest: creates real resources, then destroys them
```

Run `make help` to list every target.

## Testing

Checks run in layers, cheapest first:

| Layer | What it catches | When it runs |
| --- | --- | --- |
| fmt, validate, tflint | Formatting, syntax, provider mistakes | Every commit (pre-commit) and pull request |
| trivy, gitleaks | Insecure settings, committed secrets | Every commit and pull request |
| `terraform plan` | Changes that fail against the real AWS API | Every pull request, read-only role |
| Terratest | Infrastructure that deploys but does not work | On demand and every Monday |

Each Terratest test copies one example to a temporary folder, applies it with
a unique `tt-` name, checks that it works (for example, that the page loads
through the load balancer), then destroys it, even when a check fails.

If a run is cancelled before it destroys, the nightly cleanup workflow
deletes resources tagged `ManagedBy = terratest` that are over 3 hours old.
It only considers the resource types listed in
[`cleanup.yml`](.github/workflows/cleanup.yml), filtered by the tag in
[`cloud-nuke.yml`](.github/cloud-nuke.yml). Run it by hand with
`dry_run` (the default) to see what it would delete.

Both workflows use a separate AWS role from the plan role. It is assumed
through GitHub OIDC only by jobs in the `aws-test` environment, which only
the main branch can use. It has PowerUserAccess, plus IAM changes limited to
roles named `tt-*`. See [bootstrap/github-oidc](bootstrap/github-oidc).

A full run costs a few US cents.

## Design decisions

- [0001. Use ECS on Fargate, not EKS](docs/decisions/0001-ecs-over-eks.md)

## Licence

[MIT](LICENSE)
