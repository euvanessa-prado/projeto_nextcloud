variable "aws_region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "alb_name" {
  description = "Name of the Application Load Balancer"
  type        = string
  default     = "NC-ALB"
}

variable "target_group_name" {
  description = "Name of the Target Group"
  type        = string
  default     = "tg-nc"
}

variable "health_check_path" {
  description = "Health check path"
  type        = string
  default     = "/status.php"
}

variable "certificate_arn" {
  description = "ARN of the ACM certificate"
  type        = string
  default     = "arn:aws:acm:us-east-1:345901254214:certificate/a120c952-b02a-425a-83f9-a3d5b4beae8b"
}

variable "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  type        = string
  default     = "ecs-nextcloud"
}

variable "ecs_service_name" {
  description = "Name of the ECS service"
  type        = string
  default     = "nextcloud-service"
}

variable "ecs_task_family" {
  description = "ECS task definition family"
  type        = string
  default     = "task-nextcloud"
}

variable "container_image" {
  description = "Docker image for Nextcloud"
  type        = string
  default     = "345901254214.dkr.ecr.us-east-1.amazonaws.com/nextcloud:latest"
}

variable "container_cpu" {
  description = "CPU units for the container"
  type        = number
  default     = 512
}

variable "container_memory" {
  description = "Memory for the container in MB"
  type        = number
  default     = 2048
}

variable "desired_count" {
  description = "Desired number of tasks"
  type        = number
  default     = 1
}

variable "execution_role_arn" {
  description = "ARN of the ECS task execution role"
  type        = string
  default     = "arn:aws:iam::345901254214:role/ecsTaskExecutionRole"
}

variable "task_role_arn" {
  description = "ARN of the ECS task role"
  type        = string
  default     = "arn:aws:iam::345901254214:role/ecsTaskExecutionRole"
}

variable "efs_file_system_id" {
  description = "EFS file system ID"
  type        = string
  default     = "fs-03235ccd0f372dc5a"
}

variable "db_secret_arn" {
  description = "ARN of the database secret in Secrets Manager"
  type        = string
  default     = "arn:aws:secretsmanager:us-east-1:345901254214:secret:rds!cluster-0bfe4fd0-9561-44d2-a5ba-b43e3f22c8b9-apfIh1"
}

variable "postgres_host" {
  description = "PostgreSQL host"
  type        = string
  default     = "db-nextcloud.cluster-cw5ci80y8c8z.us-east-1.rds.amazonaws.com"
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "nextcloud"
}

variable "nextcloud_domain" {
  description = "Nextcloud domain name"
  type        = string
  default     = "nextcloud.cloud.flog.br"
}

variable "hosted_zone_id" {
  description = "Route53 hosted zone ID"
  type        = string
  default     = "Z033139227WMAEWXJWXUS"
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project     = "Nextcloud"
    Environment = "Production"
    ManagedBy   = "Terraform"
  }
}
