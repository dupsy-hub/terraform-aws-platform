output "kms_key_arn" {
  description = "ARN of the KMS key encrypting the log groups and alarm topic."
  value       = local.kms_key_arn
}

output "log_group_names" {
  description = "Log group names, keyed like the log_groups input."
  value       = { for k, g in aws_cloudwatch_log_group.this : k => g.name }
}

output "log_group_arns" {
  description = "Log group ARNs, keyed like the log_groups input."
  value       = { for k, g in aws_cloudwatch_log_group.this : k => g.arn }
}

output "alarm_topic_arn" {
  description = "ARN of the SNS topic alarms notify. Other modules can send their own alarms here."
  value       = aws_sns_topic.alarms.arn
}

output "alarm_arns" {
  description = "Alarm ARNs, keyed like the alarms input."
  value       = { for k, a in aws_cloudwatch_metric_alarm.this : k => a.arn }
}
