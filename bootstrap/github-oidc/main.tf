locals {
  github_oidc_url = "token.actions.githubusercontent.com"
  repo_name       = split("/", var.github_repository)[1]

  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# ---------------------------------------------------------------------------
# GitHub OIDC provider: lets AWS trust tokens that GitHub Actions issues.
# ---------------------------------------------------------------------------

resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://${local.github_oidc_url}"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1

  url = "https://${local.github_oidc_url}"
}

# ---------------------------------------------------------------------------
# Plan role: used by pull request workflows to run terraform plan.
# Read-only, and only this repository's pull requests can assume it.
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    # The token must be meant for AWS STS.
    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only pull request runs from this one repository, matched by its
    # immutable owner and repository IDs.
    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:sub"
      values   = ["${var.github_oidc_subject_prefix}:pull_request"]
    }
  }
}

resource "aws_iam_role" "plan" {
  name                 = "${local.repo_name}-github-plan"
  description          = "Assumed by GitHub Actions pull request runs of ${var.github_repository} to run terraform plan."
  assume_role_policy   = data.aws_iam_policy_document.plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "plan_read_only" {
  role       = aws_iam_role.plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# ---------------------------------------------------------------------------
# Test role: used by the Terratest and cleanup workflows, which create and
# delete real resources. Only jobs in the "aws-test" GitHub environment can
# assume it, and that environment only allows the main branch.
# ---------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "test_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only jobs that run in the test environment of this one repository.
    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:sub"
      values   = ["${var.github_oidc_subject_prefix}:environment:${var.test_environment}"]
    }
  }
}

resource "aws_iam_role" "test" {
  name                 = "${local.repo_name}-github-test"
  description          = "Assumed by the Terratest and cleanup workflows of ${var.github_repository} to create and delete test resources."
  assume_role_policy   = data.aws_iam_policy_document.test_trust.json
  max_session_duration = 3600
}

# Everything except IAM and account settings.
resource "aws_iam_role_policy_attachment" "test_power_user" {
  role       = aws_iam_role.test.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# PowerUserAccess excludes IAM. The examples need IAM roles, so allow IAM
# changes only to roles and instance profiles whose names start with the
# test prefix. Other roles in the account, including this one, stay out of
# reach.
data "aws_iam_policy_document" "test_iam" {
  statement {
    sid       = "ReadIam"
    actions   = ["iam:Get*", "iam:List*"]
    resources = ["*"]
  }

  statement {
    sid = "ManageTestRoles"
    actions = [
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
      "iam:UpdateAssumeRolePolicy",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:PassRole",
      "iam:CreateInstanceProfile",
      "iam:DeleteInstanceProfile",
      "iam:TagInstanceProfile",
      "iam:UntagInstanceProfile",
      "iam:AddRoleToInstanceProfile",
      "iam:RemoveRoleFromInstanceProfile",
    ]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.test_name_prefix}*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/${var.test_name_prefix}*",
    ]
  }

  # Test roles may only receive the AWS managed policies the modules use.
  statement {
    sid       = "AttachKnownPolicies"
    actions   = ["iam:AttachRolePolicy", "iam:DetachRolePolicy"]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.test_name_prefix}*"]

    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"
      values = [
        "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
        "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy",
      ]
    }
  }
}

resource "aws_iam_role_policy" "test_iam" {
  name   = "test-prefixed-iam"
  role   = aws_iam_role.test.id
  policy = data.aws_iam_policy_document.test_iam.json
}
