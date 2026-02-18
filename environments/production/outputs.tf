output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.alb.alb_arn
}

output "target_group_arn" {
  description = "ARN of the Target Group"
  value       = module.alb.target_group_arn
}

output "ecs_cluster_id" {
  description = "ID of the ECS cluster"
  value       = module.ecs.cluster_id
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = module.ecs.service_name
}

output "nextcloud_url" {
  description = "URL to access Nextcloud"
  value       = "https://${var.nextcloud_domain}"
}

output "route53_record_fqdn" {
  description = "FQDN of the Route53 record"
  value       = module.route53.record_fqdn
}
