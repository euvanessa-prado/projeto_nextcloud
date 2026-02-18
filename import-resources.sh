#!/bin/bash

# Script para importar recursos existentes para o Terraform
# Execute este script do diretório environments/production

set -e

echo "========================================="
echo "Importando recursos AWS para Terraform"
echo "========================================="
echo ""

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

cd environments/production

echo -e "${YELLOW}Inicializando Terraform...${NC}"
terraform init

echo ""
echo -e "${YELLOW}Importando ALB...${NC}"
terraform import 'module.alb.aws_lb.main' NC-ALB
echo -e "${GREEN}✓ ALB importado${NC}"

echo ""
echo -e "${YELLOW}Importando Target Group...${NC}"
terraform import 'module.alb.aws_lb_target_group.main' \
  $(aws elbv2 describe-target-groups --names tg-nc --query 'TargetGroups[0].TargetGroupArn' --output text)
echo -e "${GREEN}✓ Target Group importado${NC}"

echo ""
echo -e "${YELLOW}Importando ALB Listeners...${NC}"
ALB_ARN=$(aws elbv2 describe-load-balancers --names NC-ALB --query 'LoadBalancers[0].LoadBalancerArn' --output text)
HTTP_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`80`].ListenerArn' --output text)
HTTPS_LISTENER=$(aws elbv2 describe-listeners --load-balancer-arn $ALB_ARN --query 'Listeners[?Port==`443`].ListenerArn' --output text)

terraform import 'module.alb.aws_lb_listener.http' $HTTP_LISTENER
terraform import 'module.alb.aws_lb_listener.https' $HTTPS_LISTENER
echo -e "${GREEN}✓ Listeners importados${NC}"

echo ""
echo -e "${YELLOW}Importando Security Groups...${NC}"
ALB_SG=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=*ALB*" --query 'SecurityGroups[0].GroupId' --output text)
ECS_SG=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=*ecs*,*ECS*" --query 'SecurityGroups[0].GroupId' --output text)

terraform import 'module.alb.aws_security_group.alb' $ALB_SG
terraform import 'module.alb.aws_security_group.ecs' $ECS_SG
echo -e "${GREEN}✓ Security Groups importados${NC}"

echo ""
echo -e "${YELLOW}Importando ECS Cluster...${NC}"
terraform import 'module.ecs.aws_ecs_cluster.main' ecs-nextcloud
echo -e "${GREEN}✓ ECS Cluster importado${NC}"

echo ""
echo -e "${YELLOW}Importando ECS Service...${NC}"
terraform import 'module.ecs.aws_ecs_service.nextcloud' ecs-nextcloud/task-nextcloud-service-it9srsoa
echo -e "${GREEN}✓ ECS Service importado${NC}"

echo ""
echo -e "${YELLOW}Importando ECS Task Definition...${NC}"
terraform import 'module.ecs.aws_ecs_task_definition.nextcloud' task-nextcloud
echo -e "${GREEN}✓ ECS Task Definition importado${NC}"

echo ""
echo -e "${YELLOW}Importando CloudWatch Log Group...${NC}"
terraform import 'module.ecs.aws_cloudwatch_log_group.nextcloud' /ecs/nextcloud
echo -e "${GREEN}✓ CloudWatch Log Group importado${NC}"

echo ""
echo -e "${YELLOW}Importando Route53 Record...${NC}"
terraform import 'module.route53.aws_route53_record.nextcloud' Z033139227WMAEWXJWXUS_nextcloud.cloud.flog.br_A
echo -e "${GREEN}✓ Route53 Record importado${NC}"

echo ""
echo "========================================="
echo -e "${GREEN}✓ Importação concluída com sucesso!${NC}"
echo "========================================="
echo ""
echo "Próximos passos:"
echo "1. Execute 'terraform plan' para verificar o estado"
echo "2. Execute 'terraform apply' para sincronizar mudanças"
echo ""
