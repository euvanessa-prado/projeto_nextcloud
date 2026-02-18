#!/bin/bash

#############################################
# Script de Conexão ao Aurora via SSM
# Acesso ao RDS Aurora através de Bastion
#############################################

set -e

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ============================================
# CONFIGURAÇÕES - AJUSTE AQUI
# ============================================
BASTION_INSTANCE_ID="${BASTION_INSTANCE_ID:-i-xxxxxxxxxxxxxxxxx}"
AURORA_ENDPOINT="${AURORA_ENDPOINT:-db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com}"
AURORA_PORT="${AURORA_PORT:-5432}"  # 5432 para PostgreSQL, 3306 para MySQL
LOCAL_PORT="${LOCAL_PORT:-5433}"
AWS_REGION="${AWS_REGION:-us-east-1}"
DB_NAME="${DB_NAME:-nextcloud}"
DB_USER="${DB_USER:-postgres}"
DB_TYPE="${DB_TYPE:-postgresql}"  # postgresql ou mysql

# Banner
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════╗
║   Aurora Database Connection Tool        ║
║   Secure Access via SSM Bastion          ║
╚═══════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Verificar pré-requisitos
echo -e "${YELLOW}🔍 Verificando pré-requisitos...${NC}"

if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI não instalado${NC}"
    exit 1
fi

if ! command -v session-manager-plugin &> /dev/null; then
    echo -e "${RED}❌ Session Manager Plugin não instalado${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Pré-requisitos OK${NC}\n"

# Verificar porta local
if lsof -Pi :$LOCAL_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo -e "${RED}❌ Porta $LOCAL_PORT já está em uso${NC}"
    echo -e "${YELLOW}Processos:${NC}"
    lsof -Pi :$LOCAL_PORT -sTCP:LISTEN
    exit 1
fi

# Verificar bastion
echo -e "${YELLOW}🔍 Verificando bastion host...${NC}"
PING_STATUS=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$BASTION_INSTANCE_ID" \
    --region "$AWS_REGION" \
    --query 'InstanceInformationList[0].PingStatus' \
    --output text 2>/dev/null)

if [ "$PING_STATUS" != "Online" ]; then
    echo -e "${RED}❌ Bastion não está online no SSM${NC}"
    echo -e "${YELLOW}Status: $PING_STATUS${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Bastion online${NC}\n"

# Criar túnel
echo -e "${GREEN}🚀 Criando túnel para Aurora...${NC}\n"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Bastion:${NC} $BASTION_INSTANCE_ID"
echo -e "${GREEN}Aurora:${NC} $AURORA_ENDPOINT:$AURORA_PORT"
echo -e "${GREEN}Local:${NC} localhost:$LOCAL_PORT"
echo -e "${GREEN}Database:${NC} $DB_NAME"
echo -e "${GREEN}Type:${NC} $DB_TYPE"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# Iniciar port forwarding
aws ssm start-session \
    --target "$BASTION_INSTANCE_ID" \
    --document-name AWS-StartPortForwardingSessionToRemoteHost \
    --parameters "{\"host\":[\"$AURORA_ENDPOINT\"],\"portNumber\":[\"$AURORA_PORT\"],\"localPortNumber\":[\"$LOCAL_PORT\"]}" \
    --region "$AWS_REGION" &

TUNNEL_PID=$!

# Aguardar túnel
echo -e "${YELLOW}⏳ Aguardando túnel estar pronto...${NC}"
sleep 3

if ! ps -p $TUNNEL_PID > /dev/null 2>&1; then
    echo -e "${RED}❌ Falha ao criar túnel${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Túnel ativo!${NC}\n"

# Instruções de conexão
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}🎉 Conecte-se ao Aurora:${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

if [ "$DB_TYPE" == "postgresql" ]; then
    echo -e "${YELLOW}# PostgreSQL (psql):${NC}"
    echo -e "psql -h localhost -p $LOCAL_PORT -U $DB_USER -d $DB_NAME"
    echo ""
    echo -e "${YELLOW}# pgAdmin / DBeaver:${NC}"
    echo -e "Host: localhost"
    echo -e "Port: $LOCAL_PORT"
    echo -e "Database: $DB_NAME"
    echo -e "Username: $DB_USER"
    echo ""
    echo -e "${YELLOW}# Python (psycopg2):${NC}"
    echo -e "import psycopg2"
    echo -e "conn = psycopg2.connect("
    echo -e "    host='localhost',"
    echo -e "    port=$LOCAL_PORT,"
    echo -e "    database='$DB_NAME',"
    echo -e "    user='$DB_USER',"
    echo -e "    password='sua_senha'"
    echo -e ")"
else
    echo -e "${YELLOW}# MySQL:${NC}"
    echo -e "mysql -h localhost -P $LOCAL_PORT -u $DB_USER -p $DB_NAME"
    echo ""
    echo -e "${YELLOW}# MySQL Workbench / DBeaver:${NC}"
    echo -e "Host: localhost"
    echo -e "Port: $LOCAL_PORT"
    echo -e "Database: $DB_NAME"
    echo -e "Username: $DB_USER"
    echo ""
    echo -e "${YELLOW}# Python (pymysql):${NC}"
    echo -e "import pymysql"
    echo -e "conn = pymysql.connect("
    echo -e "    host='localhost',"
    echo -e "    port=$LOCAL_PORT,"
    echo -e "    database='$DB_NAME',"
    echo -e "    user='$DB_USER',"
    echo -e "    password='sua_senha'"
    echo -e ")"
fi

echo ""
echo -e "${RED}⚠️  Pressione Ctrl+C para encerrar o túnel${NC}\n"

# Cleanup
trap "echo -e '\n${YELLOW}🛑 Encerrando túnel...${NC}'; kill $TUNNEL_PID 2>/dev/null; echo -e '${GREEN}✅ Túnel encerrado${NC}'; exit 0" INT TERM

wait $TUNNEL_PID
