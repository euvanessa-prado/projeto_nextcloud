#!/bin/bash

#############################################
# Script de Conexão SSM ao Bastion Host
# Acesso seguro via AWS Systems Manager
#############################################

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações
BASTION_INSTANCE_ID="${BASTION_INSTANCE_ID:-i-xxxxxxxxxxxxxxxxx}"
AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_PROFILE="${AWS_PROFILE:-default}"

# Banner
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════╗
║   SSM Bastion Host Connection Tool       ║
║   Secure Access via Systems Manager      ║
╚═══════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Função para verificar comando
check_command() {
    if ! command -v "$1" &> /dev/null; then
        echo -e "${RED}❌ $1 não está instalado${NC}"
        return 1
    fi
    return 0
}

# Verificar pré-requisitos
echo -e "${YELLOW}🔍 Verificando pré-requisitos...${NC}"

if ! check_command aws; then
    echo -e "${RED}Instale AWS CLI: https://aws.amazon.com/cli/${NC}"
    exit 1
fi

if ! check_command session-manager-plugin; then
    echo -e "${RED}Instale Session Manager Plugin:${NC}"
    echo -e "${YELLOW}https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Pré-requisitos OK${NC}\n"

# Verificar credenciais AWS
echo -e "${YELLOW}🔐 Verificando credenciais AWS...${NC}"
if ! aws sts get-caller-identity --profile "$AWS_PROFILE" &> /dev/null; then
    echo -e "${RED}❌ Credenciais AWS inválidas ou não configuradas${NC}"
    echo -e "${YELLOW}Execute: aws configure --profile $AWS_PROFILE${NC}"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --profile "$AWS_PROFILE" --query Account --output text)
USER_ARN=$(aws sts get-caller-identity --profile "$AWS_PROFILE" --query Arn --output text)

echo -e "${GREEN}✅ Autenticado como:${NC} $USER_ARN"
echo -e "${GREEN}   Account ID:${NC} $ACCOUNT_ID\n"

# Listar instâncias disponíveis se não especificado
if [ "$BASTION_INSTANCE_ID" == "i-xxxxxxxxxxxxxxxxx" ]; then
    echo -e "${YELLOW}📋 Listando instâncias EC2 disponíveis no SSM...${NC}\n"
    
    aws ssm describe-instance-information \
        --region "$AWS_REGION" \
        --profile "$AWS_PROFILE" \
        --query 'InstanceInformationList[*].[InstanceId,ComputerName,PlatformName,PingStatus]' \
        --output table
    
    echo -e "\n${YELLOW}Digite o Instance ID do bastion:${NC} "
    read -r BASTION_INSTANCE_ID
fi

# Verificar status da instância
echo -e "${YELLOW}🔍 Verificando status da instância $BASTION_INSTANCE_ID...${NC}"

INSTANCE_INFO=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$BASTION_INSTANCE_ID" \
    --region "$AWS_REGION" \
    --profile "$AWS_PROFILE" \
    --output json 2>/dev/null)

if [ -z "$INSTANCE_INFO" ] || [ "$INSTANCE_INFO" == "null" ]; then
    echo -e "${RED}❌ Instância não encontrada ou não está registrada no SSM${NC}"
    exit 1
fi

PING_STATUS=$(echo "$INSTANCE_INFO" | jq -r '.InstanceInformationList[0].PingStatus')
PLATFORM=$(echo "$INSTANCE_INFO" | jq -r '.InstanceInformationList[0].PlatformName')
COMPUTER_NAME=$(echo "$INSTANCE_INFO" | jq -r '.InstanceInformationList[0].ComputerName')

if [ "$PING_STATUS" != "Online" ]; then
    echo -e "${RED}❌ Instância não está online no SSM${NC}"
    echo -e "${YELLOW}Status: $PING_STATUS${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Instância online${NC}"
echo -e "${BLUE}   Platform:${NC} $PLATFORM"
echo -e "${BLUE}   Computer Name:${NC} $COMPUTER_NAME\n"

# Conectar
echo -e "${GREEN}🚀 Conectando ao bastion host...${NC}\n"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Instance ID:${NC} $BASTION_INSTANCE_ID"
echo -e "${GREEN}Region:${NC} $AWS_REGION"
echo -e "${GREEN}Profile:${NC} $AWS_PROFILE"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# Iniciar sessão
aws ssm start-session \
    --target "$BASTION_INSTANCE_ID" \
    --region "$AWS_REGION" \
    --profile "$AWS_PROFILE"

echo -e "\n${GREEN}✅ Sessão encerrada${NC}"
