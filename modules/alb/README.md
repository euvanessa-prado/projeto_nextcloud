# Módulo ALB - Application Load Balancer

## 📋 Descrição

Este módulo gerencia um Application Load Balancer (ALB) completo para o Nextcloud, incluindo:

- Application Load Balancer público
- Target Group para ECS tasks
- Listeners HTTP e HTTPS
- Security Groups para ALB e ECS
- Configuração de SSL/TLS

## 🏗️ Recursos Criados

### 1. Application Load Balancer
- **Tipo**: Application Load Balancer
- **Scheme**: Internet-facing
- **IP Address Type**: IPv4
- **Subnets**: Múltiplas AZs para alta disponibilidade

### 2. Target Group
- **Protocol**: HTTP
- **Port**: 80
- **Target Type**: IP (para ECS Fargate) ou instance (para ECS EC2)
- **Health Check**: Configurável (padrão: `/status.php`)
- **Deregistration Delay**: 30 segundos

### 3. HTTP Listener (Porta 80)
- **Action**: Redirect para HTTPS
- **Status Code**: HTTP 301 (Permanent Redirect)

### 4. HTTPS Listener (Porta 443)
- **Protocol**: HTTPS
- **SSL Policy**: ELBSecurityPolicy-TLS13-1-2-2021-06
- **Certificate**: ACM Certificate
- **Action**: Forward para Target Group

### 5. Security Group - ALB
- **Ingress**:
  - HTTP (80) de 0.0.0.0/0
  - HTTPS (443) de 0.0.0.0/0
- **Egress**:
  - All traffic para 0.0.0.0/0

### 6. Security Group - ECS
- **Ingress**:
  - HTTP (80) do Security Group do ALB
- **Egress**:
  - All traffic para 0.0.0.0/0

## 📥 Variáveis de Entrada

| Nome | Tipo | Descrição | Padrão | Obrigatório |
|------|------|-----------|--------|-------------|
| `name` | string | Nome do ALB | - | ✅ |
| `vpc_id` | string | ID da VPC onde criar recursos | - | ✅ |
| `subnets` | list(string) | Lista de subnet IDs (mínimo 2 AZs) | - | ✅ |
| `certificate_arn` | string | ARN do certificado ACM para HTTPS | - | ✅ |
| `target_group_name` | string | Nome do target group | - | ✅ |
| `health_check_path` | string | Path para health check | `/status.php` | ❌ |
| `tags` | map(string) | Tags para aplicar aos recursos | `{}` | ❌ |

## 📤 Outputs

| Nome | Tipo | Descrição |
|------|------|-----------|
| `alb_arn` | string | ARN do Application Load Balancer |
| `alb_dns_name` | string | DNS name do ALB |
| `alb_zone_id` | string | Zone ID do ALB (para Route53) |
| `target_group_arn` | string | ARN do target group |
| `alb_security_group_id` | string | ID do security group do ALB |
| `ecs_security_group_id` | string | ID do security group do ECS |

## 💡 Exemplo de Uso

### Uso Básico

```hcl
module "alb" {
  source = "../../modules/alb"
  
  name               = "nextcloud-alb"
  vpc_id             = "vpc-0123456789abcdef0"
  subnets            = ["subnet-abc123", "subnet-def456"]
  certificate_arn    = "arn:aws:acm:us-east-1:123456789012:certificate/xxxxx"
  target_group_name  = "nextcloud-tg"
  
  tags = {
    Environment = "Production"
    Project     = "Nextcloud"
  }
}
```

### Uso com Health Check Customizado

```hcl
module "alb" {
  source = "../../modules/alb"
  
  name               = "nextcloud-alb"
  vpc_id             = var.vpc_id
  subnets            = var.public_subnets
  certificate_arn    = var.certificate_arn
  target_group_name  = "nextcloud-tg"
  health_check_path  = "/index.php/login"
  
  tags = merge(var.common_tags, {
    Component = "LoadBalancer"
  })
}
```

### Uso Completo com Outputs

```hcl
module "alb" {
  source = "../../modules/alb"
  
  name               = "nextcloud-alb"
  vpc_id             = data.aws_vpc.main.id
  subnets            = data.aws_subnets.public.ids
  certificate_arn    = aws_acm_certificate.main.arn
  target_group_name  = "nextcloud-tg"
  health_check_path  = "/status.php"
  
  tags = {
    Environment = "Production"
    Project     = "Nextcloud"
    ManagedBy   = "Terraform"
  }
}

# Usar outputs em outros recursos
resource "aws_route53_record" "alb" {
  zone_id = var.hosted_zone_id
  name    = "nextcloud.example.com"
  type    = "A"
  
  alias {
    name                   = module.alb.alb_dns_name
    zone_id                = module.alb.alb_zone_id
    evaluate_target_health = true
  }
}
```

## 🔧 Configuração Avançada

### Health Check Customizado

O health check pode ser customizado através da variável `health_check_path`:

```hcl
health_check_path = "/custom-health"
```

Configurações do health check (hardcoded no módulo):
- **Interval**: 30 segundos
- **Timeout**: 5 segundos
- **Healthy Threshold**: 2 checks consecutivos
- **Unhealthy Threshold**: 3 checks consecutivos
- **Matcher**: HTTP 200, 302

### SSL/TLS Policy

O módulo usa a política SSL mais recente da AWS:
- **Policy**: `ELBSecurityPolicy-TLS13-1-2-2021-06`
- **Suporta**: TLS 1.2 e TLS 1.3
- **Ciphers**: Apenas ciphers seguros

Para usar uma política diferente, edite `main.tf`:

```hcl
resource "aws_lb_listener" "https" {
  ssl_policy = "ELBSecurityPolicy-TLS-1-2-2017-01"  # Política mais antiga
  # ...
}
```

### Deregistration Delay

O target group tem um deregistration delay de 30 segundos (padrão: 300s).

Para ajustar, edite `main.tf`:

```hcl
resource "aws_lb_target_group" "main" {
  deregistration_delay = 60  # 60 segundos
  # ...
}
```

## 🔐 Segurança

### Security Groups

#### ALB Security Group
- **Permite**: HTTP (80) e HTTPS (443) de qualquer origem
- **Propósito**: Aceitar tráfego público da internet

#### ECS Security Group
- **Permite**: HTTP (80) apenas do ALB Security Group
- **Propósito**: Restringir acesso aos containers apenas via ALB

### Best Practices Implementadas

1. ✅ **HTTPS Obrigatório**: HTTP redireciona para HTTPS
2. ✅ **TLS Moderno**: Usa TLS 1.2+ apenas
3. ✅ **Least Privilege**: ECS aceita tráfego apenas do ALB
4. ✅ **Health Checks**: Monitora saúde dos targets
5. ✅ **Multi-AZ**: ALB em múltiplas zonas de disponibilidade

## 📊 Custos

### Application Load Balancer
- **Custo fixo**: ~$16.20/mês (730 horas)
- **LCU (Load Balancer Capacity Units)**: $0.008/hora por LCU
- **Estimativa total**: $16-25/mês (uso moderado)

### Cálculo de LCU
1 LCU = o maior valor entre:
- 25 novas conexões/segundo
- 3.000 conexões ativas/minuto
- 1 GB/hora de tráfego
- 1.000 rule evaluations/segundo

## 🐛 Troubleshooting

### ALB não aceita tráfego

```bash
# Verificar security groups
aws ec2 describe-security-groups --group-ids <ALB_SG_ID>

# Verificar listeners
aws elbv2 describe-listeners --load-balancer-arn <ALB_ARN>

# Verificar target health
aws elbv2 describe-target-health --target-group-arn <TG_ARN>
```

### Targets unhealthy

```bash
# Ver status dos targets
aws elbv2 describe-target-health --target-group-arn <TG_ARN>

# Verificar health check path
curl http://<TARGET_IP>:<PORT>/status.php

# Ver logs do ALB
aws logs tail /aws/elasticloadbalancing/app/<ALB_NAME> --follow
```

### Certificado SSL inválido

```bash
# Verificar certificado
aws acm describe-certificate --certificate-arn <CERT_ARN>

# Verificar domínio
openssl s_client -connect <ALB_DNS>:443 -servername <DOMAIN>
```

## 📚 Referências

- [AWS ALB Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [ALB Target Groups](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-target-groups.html)
- [ALB Listeners](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-listeners.html)
- [SSL Policies](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/create-https-listener.html#describe-ssl-policies)

## 📝 Changelog

### v1.0.0 (2025-11-18)
- ✅ Criação inicial do módulo
- ✅ Suporte a HTTP e HTTPS
- ✅ Security groups configurados
- ✅ Health checks configuráveis

---

**Versão**: 1.0.0  
**Última atualização**: 18/11/2025
