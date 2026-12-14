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

output "target_group_arn" {
  description = "ARN of the target group the servers register in."
  value       = aws_lb_target_group.this.arn
}

output "autoscaling_group_name" {
  description = "Name of the auto scaling group."
  value       = aws_autoscaling_group.this.name
}

output "server_security_group_id" {
  description = "Security group of the servers, for allowing them into a database or cache."
  value       = aws_security_group.servers.id
}

output "server_role_name" {
  description = "IAM role the servers use. Attach extra policies here when the app needs AWS access."
  value       = aws_iam_role.servers.name
}
