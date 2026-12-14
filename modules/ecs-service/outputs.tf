output "alb_dns_name" {
  description = "DNS name of the load balancer. Open http://<this> in a browser, or point your domain at it."
  value       = aws_lb.this.dns_name
}

output "alb_arn" {
  description = "ARN of the load balancer."
  value       = aws_lb.this.arn
}

output "alb_zone_id" {
  description = "Hosted zone ID of the load balancer, for a Route 53 alias record."
  value       = aws_lb.this.zone_id
}

output "cluster_name" {
  description = "Name of the ECS cluster."
  value       = aws_ecs_cluster.this.name
}

output "service_name" {
  description = "Name of the ECS service."
  value       = aws_ecs_service.this.name
}

output "task_role_name" {
  description = "IAM role the app's code runs as. Attach policies here when the app needs AWS access."
  value       = aws_iam_role.task.name
}

output "task_security_group_id" {
  description = "Security group of the containers, for allowing them into a database or cache."
  value       = aws_security_group.tasks.id
}

output "log_group_name" {
  description = "Log group the container writes to."
  value       = local.log_group_name
}
