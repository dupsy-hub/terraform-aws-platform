# observability

Encrypted CloudWatch log groups with retention, CloudWatch alarms, and an
encrypted SNS topic that emails you when an alarm fires.

```text
  your apps ──▶ log groups /<name>/<key> ──┐
                (retention set)            │ encrypted with
                                           ├── KMS key (rotation on)
  metrics ──▶ alarms ──▶ SNS topic ────────┘
                         │
                         └──▶ email
```

## What it does

- Creates one customer managed KMS key, with yearly rotation, used by every
  log group and the alarm topic. You can bring your own key instead.
- The key policy lets CloudWatch Logs use the key only for log groups in this
  account and region, and lets CloudWatch alarms use it only from this
  account.
- Every log group has a retention period, so old logs are deleted instead of
  being stored (and billed) forever.
- Alarms notify the SNS topic when they fire and when they recover. The topic
  accepts messages only from CloudWatch in this account, over TLS.
- Other modules can send their own alarms to the topic through the
  `alarm_topic_arn` output.

## Usage

```hcl
module "observability" {
  source = "github.com/dupsy-hub/terraform-aws-platform//modules/observability?ref=v1.0.0"

  name = "demo"

  log_groups = {
    app   = {}                        # 30 days
    audit = { retention_days = 365 }
  }

  alarm_emails = ["you@example.com"]

  alarms = {
    app-errors = {
      description = "The app logged errors in the last 5 minutes."
      namespace   = "Demo/App"
      metric_name = "Errors"
      threshold   = 0
    }
  }
}
```

## Cost

A KMS key costs about US$1 a month, prorated by the hour. Each alarm costs
about US$0.10 a month. Log storage is billed per GB, which retention keeps
small. The SNS topic and email notifications are free at this volume.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_metric_alarm.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_sns_topic.alarms](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_policy.alarms](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy) | resource |
| [aws_sns_topic_subscription.email](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.alarms_topic](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.kms](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource, for example "demo". Log groups are named /<name>/<key>. | `string` | n/a | yes |
| alarm\_emails | Email addresses to notify when an alarm fires. Each address gets a confirmation email from AWS first. | `list(string)` | `[]` | no |
| alarms | CloudWatch metric alarms, keyed by a short name. Every alarm notifies the<br/>module's SNS topic when it fires and when it recovers. | <pre>map(object({<br/>    description         = string<br/>    namespace           = string<br/>    metric_name         = string<br/>    dimensions          = optional(map(string), {})<br/>    statistic           = optional(string, "Sum")<br/>    period              = optional(number, 300)<br/>    evaluation_periods  = optional(number, 1)<br/>    threshold           = number<br/>    comparison_operator = optional(string, "GreaterThanThreshold")<br/>    treat_missing_data  = optional(string, "notBreaching")<br/>  }))</pre> | `{}` | no |
| create\_kms\_key | Create a customer managed KMS key for log groups and the alarm topic. Set false to pass your own key in kms\_key\_arn. | `bool` | `true` | no |
| kms\_deletion\_window\_days | Days AWS waits before deleting the key after it is destroyed (7 to 30). Gives time to cancel a mistake. | `number` | `30` | no |
| kms\_key\_arn | ARN of an existing KMS key to use when create\_kms\_key is false. Its key policy must allow CloudWatch Logs and CloudWatch alarms to use it. | `string` | `null` | no |
| log\_groups | Log groups to create, keyed by a short name. Each becomes /<name>/<key>.<br/>Example: { app = {}, audit = { retention\_days = 365 } } | <pre>map(object({<br/>    retention_days = optional(number, 30)<br/>  }))</pre> | `{}` | no |
| tags | Extra tags to add to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| alarm\_arns | Alarm ARNs, keyed like the alarms input. |
| alarm\_topic\_arn | ARN of the SNS topic alarms notify. Other modules can send their own alarms here. |
| kms\_key\_arn | ARN of the KMS key encrypting the log groups and alarm topic. |
| log\_group\_arns | Log group ARNs, keyed like the log\_groups input. |
| log\_group\_names | Log group names, keyed like the log\_groups input. |
<!-- END_TF_DOCS -->
