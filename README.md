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
| [`vpc`](modules/vpc) | VPC with public and private subnets, NAT gateway and flow logs | Ready |
| [`compute`](modules/compute) | Launch template, auto scaling group and application load balancer | Ready |
| [`ecs-service`](modules/ecs-service) | Container service on ECS Fargate behind a load balancer | Ready |
| [`observability`](modules/observability) | KMS-encrypted CloudWatch log groups with retention, and alarms | Ready |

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
