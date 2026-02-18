# Módulo ECS - Elastic Container Service

## 📋 Descrição

Este módulo gerencia um cluster ECS completo para executar o Nextcloud em containers, incluindo:

- ECS Cluster com Container Insights
- ECS Service com integração ao ALB
- Task Definition com configurações do Nextcloud
- CloudWatch Log Group para logs
- Integração com EFS para storage persistente
- Integração com Secrets Manager para credenciais

## 🏗️ Recursos Criados

### 1. ECS Cluster
- **Nome**: Configurável
- **Container Insights**: Habilitado
- **Capacity Providers**: EC2 ou Fargate

### 2. ECS Task Definition
- **Family**: Configurável
- **Network Mode**: awsvpc (para Fargate) ou bridge (para EC2)
- **CPU**: Configurável (512, 1024, 2048, 4096)
- **Memory**: Configurável (1024, 2048, 4096, 8192 MB)
- **Container**: Nextcloud
  - Porta: 80
  - Logs: CloudWatch
  - Volumes: EFS montado em `/var/www/html`
  - Secrets: Credenciais do banco via Secrets Manager

### 3. ECS Service
- **Launch Type**: EC2 ou Fargate
- **Desired Count**: Configurável
- **Load Balancer**: Integrado com ALB Target Group
- **Network**: Subnets privadas
- **Security Groups**: Configurável

### 4. CloudWatch Log Group
- **Nome**: `/ecs/nextcloud`
- **Retention**: 7 dias (configurável)
- **Logs**: stdout/stderr do container

## 📥 Variáveis de Entrada

| Nome | Tipo | Descrição | Obrigatório |
|------|------|-----------|-------------|
| `cluster_name` | string | Nome do cluster ECS | ✅ |
| `service_name` | string | Nome do service ECS | ✅ |
| `task_family` | string | Nome da task definition family | ✅ |
| `container_image` | string | Imagem Docker (ECR ou Docker Hub) | ✅ |
| `container_cpu` | number | CPU units (256, 512, 1024, 2048, 4096) | ✅ |
| `container_memory` | number | Memória em MB | ✅ |
| `desired_count` | number | Número desejado de tasks | ✅ |
| `target_group_arn` | string | ARN do ALB target group | ✅ |
| `subnets` | list(string) | IDs das subnets para tasks | ✅ |
| `security_groups` | list(string) | IDs dos security groups | ✅ |
| `execution_role_arn` | string | ARN da IAM role para execução | ✅ |
| `task_role_arn` | string | ARN da IAM role para a task | ✅ |
| `efs_file_system_id` | string | ID do EFS para storage | ✅ |
| `db_secret_arn` | string | ARN do secret com credenciais DB | ✅ |
| `postgres_host` | string | Hostname do PostgreSQL | ✅ |
| `postgres_db` | string | Nome do database | ✅ |
| `nextcloud_domain` | string | Domínio do Nextcloud | ✅ |
| `tags` | map(string) | Tags para recursos | ❌ |

## 📤 Outputs

| Nome | Tipo | Descrição |
|------|------|-----------|
| `cluster_id` | string | ID do cluster ECS |
| `cluster_arn` | string | ARN do cluster ECS |
| `service_name` | string | Nome do service ECS |
| `service_id` | string | ID do service ECS |
| `task_definition_arn` | string | ARN da task definition |

## 💡 Exemplo de Uso

### Uso Básico (EC2)

```hcl
module "ecs" {
  source = "../../modules/ecs"
  
  cluster_name          = "nextcloud-cluster"
  service_name          = "nextcloud-service"
  task_family           = "nextcloud-task"
  container_image       = "nextcloud:latest"
  container_cpu         = 512
  container_memory      = 2048
  desired_count         = 1
  target_group_arn      = module.alb.target_group_arn
  subnets               = data.aws_subnets.private.ids
  security_groups       = [module.alb.ecs_security_group_id]
  execution_role_arn    = aws_iam_role.ecs_execution.arn
  task_role_arn         = aws_iam_role.ecs_task.arn
  efs_file_system_id    = aws_efs_file_system.nextcloud.id
  db_secret_arn         = aws_secretsmanager_secret.db.arn
  postgres_host         = aws_rds_cluster.main.endpoint
  postgres_db           = "nextcloud"
  nextcloud_domain      = "nextcloud.example.com"
  
  tags = {
    Environment = "Production"
    Project     = "Nextcloud"
  }
}
```

### Uso com ECR

```hcl
module "ecs" {
  source = "../../modules/ecs"
  
  cluster_name     = "nextcloud-cluster"
  service_name     = "nextcloud-service"
  task_family      = "nextcloud-task"
  container_image  = "123456789012.dkr.ecr.us-east-1.amazonaws.com/nextcloud:v1.0"
  container_cpu    = 1024
  container_memory = 4096
  desired_count    = 2  # Alta disponibilidade
  
  # ... outras variáveis
}
```

### Uso com Auto Scaling

```hcl
module "ecs" {
  source = "../../modules/ecs"
  
  # ... configuração básica
  
  desired_count = 2
}

# Auto Scaling Target
resource "aws_appautoscaling_target" "ecs" {
  max_capacity       = 10
  min_capacity       = 2
  resource_id        = "service/${module.ecs.cluster_id}/${module.ecs.service_name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Auto Scaling Policy - CPU
resource "aws_appautoscaling_policy" "cpu" {
  name               = "cpu-autoscaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs.service_namespace
  
  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value = 70.0
  }
}
```

## 🔧 Configuração do Container

### Variáveis de Ambiente

O container Nextcloud é configurado com as seguintes variáveis:

```hcl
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
```

### Secrets

Credenciais sensíveis são carregadas do Secrets Manager:

```hcl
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
```

### Volumes EFS

O EFS é montado para persistência de dados:

```hcl
volume {
  name = "EFSNC"
  
  efs_volume_configuration {
    file_system_id = var.efs_file_system_id
    root_directory = "/"
  }
}

# No container
mountPoints = [
  {
    sourceVolume  = "EFSNC"
    containerPath = "/var/www/html"
    readOnly      = false
  }
]
```

## 🔐 IAM Roles

### Execution Role

Necessária para o ECS Agent:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken",
        "ecr:BatchCheckLayerAvailability",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "secretsmanager:GetSecretValue"
      ],
      "Resource": "*"
    }
  ]
}
```

### Task Role

Necessária para a aplicação:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ],
      "Resource": "arn:aws:s3:::nextcloud-bucket/*"
    }
  ]
}
```

## 📊 Monitoramento

### CloudWatch Logs

Logs são enviados para CloudWatch:

```bash
# Ver logs em tempo real
aws logs tail /ecs/nextcloud --follow

# Ver logs de uma task específica
aws logs tail /ecs/nextcloud --follow --filter-pattern "task-id"

# Buscar erros
aws logs filter-log-events \
  --log-group-name /ecs/nextcloud \
  --filter-pattern "ERROR"
```

### Container Insights

Métricas disponíveis:
- CPU Utilization
- Memory Utilization
- Network In/Out
- Task Count
- Service CPU/Memory

```bash
# Ver métricas via CLI
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=nextcloud-service \
  --start-time 2025-11-18T00:00:00Z \
  --end-time 2025-11-18T23:59:59Z \
  --period 3600 \
  --statistics Average
```

## 🔄 Deployment

### Rolling Update

Por padrão, o ECS faz rolling updates:

```hcl
deployment_configuration {
  maximum_percent         = 200  # Pode ter 2x tasks durante deploy
  minimum_healthy_percent = 50   # Mantém pelo menos 50% rodando
}
```

### Blue/Green Deployment

Para implementar blue/green:

```hcl
deployment_controller {
  type = "CODE_DEPLOY"
}
```

### Forçar Nova Deployment

```bash
# Via CLI
aws ecs update-service \
  --cluster nextcloud-cluster \
  --service nextcloud-service \
  --force-new-deployment

# Via Terraform
terraform taint module.ecs.aws_ecs_service.nextcloud
terraform apply
```

## 📊 Custos

### ECS EC2
- **Instâncias**: Custo das EC2 instances
- **Exemplo**: t3.medium = ~$30/mês
- **ECS**: Sem custo adicional

### ECS Fargate
- **vCPU**: $0.04048/hora por vCPU
- **Memory**: $0.004445/hora por GB
- **Exemplo** (0.5 vCPU, 2GB): ~$35/mês

### CloudWatch Logs
- **Ingestão**: $0.50/GB
- **Storage**: $0.03/GB/mês
- **Exemplo** (10GB/mês): ~$5-10/mês

## 🐛 Troubleshooting

### Tasks não iniciam

```bash
# Ver eventos do service
aws ecs describe-services \
  --cluster nextcloud-cluster \
  --services nextcloud-service \
  --query 'services[0].events'

# Ver stopped tasks
aws ecs list-tasks \
  --cluster nextcloud-cluster \
  --desired-status STOPPED

# Ver detalhes de uma task
aws ecs describe-tasks \
  --cluster nextcloud-cluster \
  --tasks <TASK_ARN>
```

### Container crashando

```bash
# Ver logs do container
aws logs tail /ecs/nextcloud --follow

# Ver exit code
aws ecs describe-tasks \
  --cluster nextcloud-cluster \
  --tasks <TASK_ARN> \
  --query 'tasks[0].containers[0].exitCode'
```

### Problemas de rede

```bash
# Verificar security groups
aws ec2 describe-security-groups --group-ids <SG_ID>

# Verificar subnets
aws ec2 describe-subnets --subnet-ids <SUBNET_ID>

# Testar conectividade
aws ecs execute-command \
  --cluster nextcloud-cluster \
  --task <TASK_ARN> \
  --container nextcloud \
  --interactive \
  --command "/bin/bash"
```

## 📚 Referências

- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [ECS Task Definitions](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definitions.html)
- [ECS Services](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ecs_services.html)
- [Container Insights](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/ContainerInsights.html)

## 📝 Changelog

### v1.0.0 (2025-11-18)
- ✅ Criação inicial do módulo
- ✅ Suporte a EC2 e Fargate
- ✅ Integração com EFS
- ✅ Integração com Secrets Manager
- ✅ CloudWatch Logs configurado

---

**Versão**: 1.0.0  
**Última atualização**: 18/11/2025
