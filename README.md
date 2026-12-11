# terraform-aws-platform

Reusable, tested Terraform modules for building a small AWS platform:
networking, compute, containers and observability.

Every module ships with a working example, automated tests and generated
documentation. CI uses GitHub OIDC, so no long-lived AWS keys are stored
anywhere.

> Status: in progress. Modules are added one at a time; the table below shows
> what is ready.

## Modules

| Module | What it creates | Status |
| --- | --- | --- |
| [`vpc`](modules/vpc) | VPC with public and private subnets, NAT gateway and flow logs | In progress |
| [`compute`](modules/compute) | Launch template, auto scaling group and application load balancer | Planned |
| [`ecs-service`](modules/ecs-service) | Container service on ECS Fargate behind a load balancer | Planned |
| [`observability`](modules/observability) | KMS-encrypted CloudWatch log groups with retention, and alarms | Planned |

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

## Design decisions

- [0001. Use ECS on Fargate, not EKS](docs/decisions/0001-ecs-over-eks.md)

## Licence

[MIT](LICENSE)
