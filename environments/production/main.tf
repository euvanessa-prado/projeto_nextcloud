terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  
  backend "s3" {
    bucket         = "nextcloud-terraform-state-1763495688"
    key            = "production/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "nextcloud-terraform-locks"
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = "Nextcloud"
      Environment = "Production"
      ManagedBy   = "Terraform"
    }
  }
}

# Data sources for existing resources
data "aws_vpc" "main" {
  filter {
    name   = "tag:Name"
    values = ["next-cloud-vpc"]
  }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }
  
  filter {
    name   = "tag:Name"
    values = ["*private*"]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }
  
  filter {
    name   = "tag:Name"
    values = ["*public*"]
  }
}

# ALB Module
module "alb" {
  source = "../../modules/alb"
  
  name               = var.alb_name
  vpc_id             = data.aws_vpc.main.id
  subnets            = data.aws_subnets.public.ids
  certificate_arn    = var.certificate_arn
  target_group_name  = var.target_group_name
  health_check_path  = var.health_check_path
  
  tags = var.tags
}

# ECS Module
module "ecs" {
  source = "../../modules/ecs"
  
  cluster_name          = var.ecs_cluster_name
  service_name          = var.ecs_service_name
  task_family           = var.ecs_task_family
  container_image       = var.container_image
  container_cpu         = var.container_cpu
  container_memory      = var.container_memory
  desired_count         = var.desired_count
  target_group_arn      = module.alb.target_group_arn
  subnets               = data.aws_subnets.private.ids
  security_groups       = [module.alb.ecs_security_group_id]
  execution_role_arn    = var.execution_role_arn
  task_role_arn         = var.task_role_arn
  efs_file_system_id    = var.efs_file_system_id
  db_secret_arn         = var.db_secret_arn
  postgres_host         = var.postgres_host
  postgres_db           = var.postgres_db
  nextcloud_domain      = var.nextcloud_domain
  
  tags = var.tags
}

# Route53 Module
module "route53" {
  source = "../../modules/route53"
  
  domain_name     = var.nextcloud_domain
  hosted_zone_id  = var.hosted_zone_id
  alb_dns_name    = module.alb.alb_dns_name
  alb_zone_id     = module.alb.alb_zone_id
  
  tags = var.tags
}
