output "url" {
  description = "Open this in a browser to see the container's page."
  value       = "http://${module.ecs_service.alb_dns_name}"
}

output "cluster_name" {
  description = "Name of the ECS cluster."
  value       = module.ecs_service.cluster_name
}

output "log_group_name" {
  description = "Log group the containers write to."
  value       = module.ecs_service.log_group_name
}
