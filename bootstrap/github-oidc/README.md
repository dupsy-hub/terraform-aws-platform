# github-oidc (bootstrap)

One-time setup that lets GitHub Actions log in to AWS without stored keys.

It creates:

- the GitHub OIDC provider in IAM (or reuses the existing one), so AWS
  trusts tokens issued by GitHub Actions
- a **plan role**, `terraform-aws-platform-github-plan`, with read-only
  access, that only this repository's pull request runs can assume
- a **test role**, `terraform-aws-platform-github-test`, for the Terratest
  and cleanup workflows. Only jobs in the `aws-test` GitHub environment can
  assume it (subject `...:environment:aws-test`). It has PowerUserAccess,
  plus IAM changes limited to roles and instance profiles named `tt-*`, and
  it may attach only the two AWS managed policies the modules use

```text
GitHub Actions (pull request run)
   │  1. asks GitHub for a signed OIDC token
   │     sub = repo:dupsy-hub@106795442/terraform-aws-platform@1492474164:pull_request
   ▼
AWS STS  AssumeRoleWithWebIdentity
   │  2. checks the token's signature, audience and subject
   ▼
Temporary credentials for the plan role (1 hour, read-only)
```

## Apply it

Run once from a laptop with admin credentials (for example after
`aws login`). State stays local and is git-ignored.

```bash
cd bootstrap/github-oidc
terraform init
terraform apply                                # new account
terraform apply -var create_oidc_provider=false  # provider already exists
```

Then store the role ARN where the workflow can read it:

```bash
gh variable set AWS_PLAN_ROLE_ARN --body "$(terraform output -raw plan_role_arn)"
```

Create the test environment, allow only the main branch to use it, and
store the test role ARN:

```bash
gh api -X PUT repos/dupsy-hub/terraform-aws-platform/environments/aws-test -F 'deployment_branch_policy[protected_branches]=true' -F 'deployment_branch_policy[custom_branch_policies]=false'
gh variable set AWS_TEST_ROLE_ARN --body "$(terraform output -raw test_role_arn)"
```

The ARN is not a secret: the trust policy, not the ARN, decides who can
use the role.

## Subject claim format

GitHub uses immutable subject claims for newer repositories: the subject
includes the owner and repository IDs, not only their names, so a deleted
or renamed repository cannot be re-created by someone else to take over
the role. The trust policy matches that exact format. Check what your
repository sends with:

```bash
gh api repos/dupsy-hub/terraform-aws-platform/actions/oidc/customization/sub
```
