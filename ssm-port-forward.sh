#!/bin/bash

#############################################
# Script de Port Forwarding via SSM
# Túnel para serviços internos via Bastion
#############################################

set -e

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações padrão
BASTION_INSTANCE_ID="${BASTION_INSTANCE_ID:-i-xxxxxxxxxxxxxxxxx}"
AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_PROFILE="${AWS_PROFILE:-default}"

# Banner
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════╗
║   SSM Port Forwarding Tool               ║
║   Tunnel to Internal Services            ║
╚═══════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Menu de serviços pré-configurados
show_menu() {
    echo -e "${YELLOW}Selecione o serviço:${NC}\n"
    echo "1) RDS PostgreSQL (porta 5432)"
    echo "2) RDS MySQL (porta 3306)"
    echo "3) Redis (porta 6379)"
    echo "4) Custom (especificar manualmente)"
    echo "5) Sair"
    echo ""
    read -p "Opção: " choice
    
    case $choice in
        1)
            REMOTE_HOST="${DB_HOST:-db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com}"
            REMOTE_PORT="5432"
            LOCAL_PORT="5433"
            SERVICE_NAME="PostgreSQL"
            ;;
        2)
            REMOTE_HOST="${DB_HOST:-db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com}"
            REMOTE_PORT="3306"
            LOCAL_PORT="3307"
            SERVICE_NAME="MySQL"
            ;;
        3)
            REMOTE_HOST="${REDIS_HOST:-redis.xxxxx.cache.amazonaws.com}"
            REMOTE_PORT="6379"
            LOCAL_PORT="6380"
            SERVICE_NAME="Redis"
            ;;
        4)
            read -p "Host remoto: " REMOTE_HOST
            read -p "Porta remota: " REMOTE_PORT
            read -p "Porta local: " LOCAL_PORT
            SERVICE_NAME="Custom"
            ;;
        5)
            echo -e "${GREEN}Saindo...${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}Opção inválida${NC}"
            exit 1
            ;;
    esac
}

# Verificar se porta está em uso
check_port() {
    if lsof -Pi :$1 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo -e "${RED}❌ Porta $1 já está em uso${NC}"
        echo -e "${YELLOW}Processos usando a porta:${NC}"
        lsof -Pi :$1 -sTCP:LISTEN
        return 1
    fi
    return 0
}

# Verificar pré-requisitos
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI não instalado${NC}"
    exit 1
fi

if ! command -v session-manager-plugin &> /dev/null; then
    echo -e "${RED}❌ Session Manager Plugin não instalado${NC}"
    exit 1
fi

# Mostrar menu
show_menu

# Verificar porta local
if ! check_port "$LOCAL_PORT"; then
    exit 1
fi

# Verificar instância
echo -e "${YELLOW}🔍 Verificando bastion host...${NC}"
PING_STATUS=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$BASTION_INSTANCE_ID" \
    --region "$AWS_REGION" \
    --profile "$AWS_PROFILE" \
    --query 'InstanceInformationList[0].PingStatus' \
    --output text 2>/dev/null)

if [ "$PING_STATUS" != "Online" ]; then
    echo -e "${RED}❌ Bastion não está online${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Bastion online${NC}\n"

# Criar túnel
echo -e "${GREEN}🚀 Criando túnel para $SERVICE_NAME...${NC}\n"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Bastion:${NC} $BASTION_INSTANCE_ID"
echo -e "${GREEN}Remote:${NC} $REMOTE_HOST:$REMOTE_PORT"
echo -e "${GREEN}Local:${NC} localhost:$LOCAL_PORT"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# Iniciar port forwarding
aws ssm start-session \
    --target "$BASTION_INSTANCE_ID" \
    --document-name AWS-StartPortForwardingSessionToRemoteHost \
    --parameters "{\"host\":[\"$REMOTE_HOST\"],\"portNumber\":[\"$REMOTE_PORT\"],\"localPortNumber\":[\"$LOCAL_PORT\"]}" \
    --region "$AWS_REGION" \
    --profile "$AWS_PROFILE" &

TUNNEL_PID=$!

# Aguardar túnel
sleep 3

if ! ps -p $TUNNEL_PID > /dev/null 2>&1; then
    echo -e "${RED}❌ Falha ao criar túnel${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Túnel ativo!${NC}\n"
echo -e "${YELLOW}Conecte-se em: localhost:$LOCAL_PORT${NC}"
echo -e "${RED}Pressione Ctrl+C para encerrar${NC}\n"

# Cleanup ao sair
trap "echo -e '\n${YELLOW}Encerrando túnel...${NC}'; kill $TUNNEL_PID 2>/dev/null; echo -e '${GREEN}✅ Túnel encerrado${NC}'; exit 0" INT TERM

wait $TUNNEL_PID
