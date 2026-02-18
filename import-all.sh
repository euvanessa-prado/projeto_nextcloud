#!/bin/bash

set -e

cd "$(dirname "$0")/environments/production"

echo "========================================="
echo "Importando Recursos AWS para Terraform"
echo "========================================="
echo ""

# Função para importar com tratamento de erro
import_resource() {
    local resource=$1
    local id=$2
    local name=$3
    
    echo "Importando $name..."
    if terraform import "$resource" "$id" 2>&1 | grep -q "Successfully imported"; then
        echo "✓ $name importado com sucesso"
    elif terraform state show "$resource" >/dev/null 2>&1; then
        echo "⚠ $name já existe no state"
    else
        echo "✗ Erro ao importar $name"
        return 1
    fi
    echo ""
}

# Obter IDs dos recursos
echo "Coletando IDs dos recursos..."
ALB_ARN=$(aws elbv2 describe-load-balancers --names NC-ALB --query 'LoadBalancers[0].LoadBalancerArn' --output text)
TG_ARN=$(aws elbv2 describe-target-groups --names tg-nc --query 'TargetGroups[0].TargetGroupArn' --output text)
HTTP_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`80`].ListenerArn' --output text)
HTTPS_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`443`].ListenerArn' --output text)
ALB_SG=$(aws ec2 describe-security-groups --filters "Name=tag:Name,Values=*ALB*,*alb*" --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "")
ECS_SG=$(aws ec2 describe-security-groups --filters "Name=tag:Name,Values=*ecs*,*ECS*" --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "")

echo "✓ IDs coletados"
echo ""

# Importar recursos
import_resource "module.alb.aws_lb.main" "$ALB_ARN" "Application Load Balancer"
import_resource "module.alb.aws_lb_target_group.main" "$TG_ARN" "Target Group"
import_resource "module.alb.aws_lb_listener.http" "$HTTP_LISTENER" "HTTP Listener"
import_resource "module.alb.aws_lb_listener.https" "$HTTPS_LISTENER" "HTTPS Listener"

if [ -n "$ALB_SG" ]; then
    import_resource "module.alb.aws_security_group.alb" "$ALB_SG" "ALB Security Group"
fi

if [ -n "$ECS_SG" ]; then
    import_resource "module.alb.aws_security_group.ecs" "$ECS_SG" "ECS Security Group"
fi

import_resource "module.ecs.aws_ecs_cluster.main" "ecs-nextcloud" "ECS Cluster"
import_resource "module.ecs.aws_ecs_service.nextcloud" "ecs-nextcloud/task-nextcloud-service-it9srsoa" "ECS Service"
import_resource "module.ecs.aws_ecs_task_definition.nextcloud" "task-nextcloud" "ECS Task Definition"
import_resource "module.ecs.aws_cloudwatch_log_group.nextcloud" "/ecs/nextcloud" "CloudWatch Log Group"
import_resource "module.route53.aws_route53_record.nextcloud" "Z033139227WMAEWXJWXUS_nextcloud.cloud.flog.br_A" "Route53 Record"

echo "========================================="
echo "✓ Importação Concluída!"
echo "========================================="
echo ""
echo "Próximos passos:"
echo "1. terraform plan    # Verificar estado"
echo "2. terraform apply   # Sincronizar mudanças"
echo ""
