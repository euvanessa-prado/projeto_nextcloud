#!/bin/bash

set -e

cd "$(dirname "$0")/environments/production"

echo "========================================="
echo "Importando Recursos AWS para Terraform"
echo "========================================="
echo ""

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Função para importar com tratamento de erro
import_resource() {
    local resource=$1
    local id=$2
    local name=$3
    
    echo -e "${YELLOW}Importando $name...${NC}"
    if terraform state show "$resource" >/dev/null 2>&1; then
        echo -e "${GREEN}✓ $name já existe no state${NC}"
        echo ""
        return 0
    fi
    
    if terraform import "$resource" "$id" 2>&1 | tee /tmp/tf-import.log | grep -q "Import successful"; then
        echo -e "${GREEN}✓ $name importado com sucesso${NC}"
        echo ""
        return 0
    else
        echo -e "${RED}✗ Erro ao importar $name${NC}"
        cat /tmp/tf-import.log
        echo ""
        return 1
    fi
}

# Obter IDs dos recursos
echo "Coletando IDs dos recursos..."

ALB_ARN=$(aws elbv2 describe-load-balancers --names NC-ALB --query 'LoadBalancers[0].LoadBalancerArn' --output text)
echo "ALB ARN: $ALB_ARN"

TG_ARN=$(aws elbv2 describe-target-groups --names tg-nc --query 'TargetGroups[0].TargetGroupArn' --output text)
echo "Target Group ARN: $TG_ARN"

HTTP_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`80`].ListenerArn' --output text)
echo "HTTP Listener ARN: $HTTP_LISTENER"

HTTPS_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`443`].ListenerArn' --output text)
echo "HTTPS Listener ARN: $HTTPS_LISTENER"

ALB_SG=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=*ALB*,*alb*" --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "")
echo "ALB Security Group: $ALB_SG"

ECS_SG=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=*ecs*,*ECS*,*nextcloud*" --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo "")
echo "ECS Security Group: $ECS_SG"

ECS_SERVICE=$(aws ecs list-services --cluster ecs-nextcloud --query 'serviceArns[0]' --output text | awk -F'/' '{print $NF}')
echo "ECS Service: $ECS_SERVICE"

echo -e "${GREEN}✓ IDs coletados${NC}"
echo ""

# Importar recursos
import_resource "module.alb.aws_lb.main" "$ALB_ARN" "Application Load Balancer"
import_resource "module.alb.aws_lb_target_group.main" "$TG_ARN" "Target Group"
import_resource "module.alb.aws_lb_listener.http" "$HTTP_LISTENER" "HTTP Listener"
import_resource "module.alb.aws_lb_listener.https" "$HTTPS_LISTENER" "HTTPS Listener"

if [ -n "$ALB_SG" ] && [ "$ALB_SG" != "None" ]; then
    import_resource "module.alb.aws_security_group.alb" "$ALB_SG" "ALB Security Group"
fi

if [ -n "$ECS_SG" ] && [ "$ECS_SG" != "None" ]; then
    import_resource "module.alb.aws_security_group.ecs" "$ECS_SG" "ECS Security Group"
fi

import_resource "module.ecs.aws_ecs_cluster.main" "ecs-nextcloud" "ECS Cluster"
import_resource "module.ecs.aws_ecs_service.nextcloud" "ecs-nextcloud/$ECS_SERVICE" "ECS Service"
TASK_DEF_ARN=$(aws ecs describe-task-definition --task-definition task-nextcloud --query 'taskDefinition.taskDefinitionArn' --output text)
import_resource "module.ecs.aws_ecs_task_definition.nextcloud" "$TASK_DEF_ARN" "ECS Task Definition"
import_resource "module.ecs.aws_cloudwatch_log_group.nextcloud" "/ecs/nextcloud" "CloudWatch Log Group"
import_resource "module.route53.aws_route53_record.nextcloud" "Z033139227WMAEWXJWXUS_nextcloud.cloud.flog.br_A" "Route53 Record"

echo "========================================="
echo -e "${GREEN}✓ Importação Concluída!${NC}"
echo "========================================="
echo ""
echo "Próximos passos:"
echo "1. terraform state list  # Ver recursos importados"
echo "2. terraform plan        # Verificar estado"
echo "3. terraform apply       # Sincronizar mudanças"
echo ""
