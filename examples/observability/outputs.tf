output "kms_key_arn" {
  description = "ARN of the KMS key."
  value       = module.observability.kms_key_arn
}

output "log_group_names" {
  description = "Names of the log groups."
  value       = module.observability.log_group_names
}

output "alarm_topic_arn" {
  description = "ARN of the SNS topic alarms notify."
  value       = module.observability.alarm_topic_arn
}
