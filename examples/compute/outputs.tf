output "url" {
  description = "Open this in a browser. Refresh to see different servers answer."
  value       = "http://${module.compute.alb_dns_name}"
}

output "autoscaling_group_name" {
  description = "Name of the auto scaling group."
  value       = module.compute.autoscaling_group_name
}
