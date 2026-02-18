# ECS Cluster
resource "aws_ecs_cluster" "main" {
  name = var.cluster_name

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(var.tags, {
    Name = var.cluster_name
  })
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "nextcloud" {
  name              = "/ecs/nextcloud"
  retention_in_days = 7

  tags = var.tags
}

# ECS Task Definition
resource "aws_ecs_task_definition" "nextcloud" {
  family                   = var.task_family
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  cpu                      = var.container_cpu
  memory                   = var.container_memory
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = "nextcloud"
      image     = var.container_image
      cpu       = var.container_cpu
      memory    = var.container_memory
      essential = true

      environment = [
        {
          name  = "POSTGRES_HOST"
          value = var.postgres_host
        },
        {
          name  = "POSTGRES_DB"
          value = var.postgres_db
        },
        {
          name  = "NEXTCLOUD_TRUSTED_DOMAINS"
          value = "${var.nextcloud_domain} alb.cloud.flog.br"
        },
        {
          name  = "OVERWRITEPROTOCOL"
          value = "https"
        },
        {
          name  = "OVERWRITEHOST"
          value = var.nextcloud_domain
        },
        {
          name  = "OVERWRITECLIURL"
          value = "https://${var.nextcloud_domain}"
        },
        {
          name  = "TRUSTED_PROXIES"
          value = "10.0.0.0/8 172.16.0.0/12"
        },
        {
          name  = "APACHE_DISABLE_REWRITE_IP"
          value = "1"
        }
      ]

      secrets = [
        {
          name      = "POSTGRES_USER"
          valueFrom = "${var.db_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_PASSWORD"
          valueFrom = "${var.db_secret_arn}:password::"
        }
      ]

      mountPoints = [
        {
          sourceVolume  = "EFSNC"
          containerPath = "/var/www/html"
          readOnly      = false
        }
      ]

      portMappings = [
        {
          containerPort = 80
          hostPort      = 0
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.nextcloud.name
          "awslogs-region"        = "us-east-1"
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  volume {
    name = "EFSNC"

    efs_volume_configuration {
      file_system_id = var.efs_file_system_id
      root_directory = "/"
    }
  }

  tags = merge(var.tags, {
    Name = var.task_family
  })
}

# ECS Service
resource "aws_ecs_service" "nextcloud" {
  name            = var.service_name
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.nextcloud.arn
  desired_count   = var.desired_count
  launch_type     = "EC2"

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "nextcloud"
    container_port   = 80
  }

  tags = merge(var.tags, {
    Name = var.service_name
  })
}
