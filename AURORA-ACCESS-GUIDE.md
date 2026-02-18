# 🗄️ Guia de Acesso ao Aurora Database

Guia completo para acessar o RDS Aurora através de bastion host usando AWS Systems Manager.

## 📋 Pré-requisitos

1. **AWS CLI** instalado e configurado
2. **Session Manager Plugin** instalado
3. **Instância Bastion** com SSM Agent rodando
4. **Credenciais AWS** configuradas

## 🚀 Métodos de Acesso

### Método 1: Script `aurora-connect.sh` (Mais Fácil)

```bash
# 1. Configure as variáveis
export BASTION_INSTANCE_ID="i-0123456789abcdef0"
export AURORA_ENDPOINT="db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com"
export DB_NAME="nextcloud"
export DB_USER="postgres"
export DB_TYPE="postgresql"  # ou "mysql"

# 2. Execute o script
./aurora-connect.sh

# 3. Em outro terminal, conecte-se
psql -h localhost -p 5433 -U postgres -d nextcloud
```

### Método 2: Script `ssm-port-forward.sh`

```bash
# 1. Execute o script
./ssm-port-forward.sh

# 2. Selecione a opção:
#    1) RDS PostgreSQL (porta 5432)
#    2) RDS MySQL (porta 3306)

# 3. Conecte-se
psql -h localhost -p 5433 -U postgres -d nextcloud
```

### Método 3: Comando AWS CLI Direto

**PostgreSQL Aurora:**
```bash
aws ssm start-session \
    --target i-0123456789abcdef0 \
    --document-name AWS-StartPortForwardingSessionToRemoteHost \
    --parameters '{"host":["db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com"],"portNumber":["5432"],"localPortNumber":["5433"]}' \
    --region us-east-1
```

**MySQL Aurora:**
```bash
aws ssm start-session \
    --target i-0123456789abcdef0 \
    --document-name AWS-StartPortForwardingSessionToRemoteHost \
    --parameters '{"host":["db-nextcloud.cluster-xxxxx.us-east-1.rds.amazonaws.com"],"portNumber":["3306"],"localPortNumber":["3307"]}' \
    --region us-east-1
```

## 🔌 Conectando ao Banco

### PostgreSQL

**Via psql:**
```bash
psql -h localhost -p 5433 -U postgres -d nextcloud
```

**Via pgAdmin:**
- Host: `localhost`
- Port: `5433`
- Database: `nextcloud`
- Username: `postgres`
- Password: [sua senha]

**Via Python:**
```python
import psycopg2

conn = psycopg2.connect(
    host='localhost',
    port=5433,
    database='nextcloud',
    user='postgres',
    password='sua_senha'
)

cursor = conn.cursor()
cursor.execute("SELECT version();")
print(cursor.fetchone())
```

**Via Node.js:**
```javascript
const { Client } = require('pg');

const client = new Client({
  host: 'localhost',
  port: 5433,
  database: 'nextcloud',
  user: 'postgres',
  password: 'sua_senha'
});

await client.connect();
const res = await client.query('SELECT NOW()');
console.log(res.rows[0]);
```

### MySQL

**Via mysql client:**
```bash
mysql -h localhost -P 3307 -u admin -p nextcloud
```

**Via MySQL Workbench:**
- Hostname: `localhost`
- Port: `3307`
- Username: `admin`
- Password: [sua senha]

**Via Python:**
```python
import pymysql

conn = pymysql.connect(
    host='localhost',
    port=3307,
    user='admin',
    password='sua_senha',
    database='nextcloud'
)

cursor = conn.cursor()
cursor.execute("SELECT VERSION()")
print(cursor.fetchone())
```

## 📊 Comandos Úteis

### Obter Informações do Aurora

```bash
# Listar clusters Aurora
aws rds describe-db-clusters \
    --query 'DBClusters[*].[DBClusterIdentifier,Endpoint,Engine,Status]' \
    --output table

# Detalhes de um cluster específico
aws rds describe-db-clusters \
    --db-cluster-identifier nextcloud-cluster \
    --query 'DBClusters[0].[Endpoint,ReaderEndpoint,Port,Engine,EngineVersion]' \
    --output table

# Listar instâncias do cluster
aws rds describe-db-instances \
    --filters "Name=db-cluster-id,Values=nextcloud-cluster" \
    --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceClass,AvailabilityZone,DBInstanceStatus]' \
    --output table
```

### Verificar Conectividade

```bash
# Verificar se o túnel está ativo
lsof -i :5433

# Testar conexão (PostgreSQL)
pg_isready -h localhost -p 5433

# Testar conexão (MySQL)
mysqladmin -h localhost -P 3307 -u admin -p ping
```

### Obter Credenciais do Secrets Manager

```bash
# Listar secrets
aws secretsmanager list-secrets \
    --query 'SecretList[*].[Name,ARN]' \
    --output table

# Obter credenciais
aws secretsmanager get-secret-value \
    --secret-id rds!cluster-xxxxx \
    --query SecretString \
    --output text | jq .

# Extrair apenas a senha
aws secretsmanager get-secret-value \
    --secret-id rds!cluster-xxxxx \
    --query SecretString \
    --output text | jq -r .password
```

## 🔧 Troubleshooting

### Erro: "Port already in use"

```bash
# Verificar processo usando a porta
lsof -i :5433

# Matar processo
kill -9 <PID>

# Ou usar outra porta
export LOCAL_PORT="5434"
./aurora-connect.sh
```

### Erro: "Connection refused"

**Verificar:**
1. Túnel SSM está ativo
2. Security Group do Aurora permite tráfego do bastion
3. Endpoint do Aurora está correto

```bash
# Verificar security groups do Aurora
aws rds describe-db-clusters \
    --db-cluster-identifier nextcloud-cluster \
    --query 'DBClusters[0].VpcSecurityGroups'

# Verificar regras do security group
aws ec2 describe-security-groups \
    --group-ids sg-xxxxx \
    --query 'SecurityGroups[0].IpPermissions'
```

### Erro: "Authentication failed"

```bash
# Obter credenciais corretas do Secrets Manager
aws secretsmanager get-secret-value \
    --secret-id rds!cluster-xxxxx \
    --query SecretString \
    --output text | jq .

# Resetar senha do usuário (se necessário)
aws rds modify-db-cluster \
    --db-cluster-identifier nextcloud-cluster \
    --master-user-password "nova_senha" \
    --apply-immediately
```

### Erro: "Bastion not available"

```bash
# Verificar status da instância no SSM
aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=i-xxxxx" \
    --query 'InstanceInformationList[0].[PingStatus,LastPingDateTime]'

# Verificar logs do SSM Agent na instância
# (conecte via console ou outro método)
sudo systemctl status amazon-ssm-agent
sudo tail -f /var/log/amazon/ssm/amazon-ssm-agent.log
```

## 📝 Exemplos de Queries

### PostgreSQL

```sql
-- Listar databases
\l

-- Conectar a um database
\c nextcloud

-- Listar tabelas
\dt

-- Ver estrutura de uma tabela
\d oc_users

-- Queries úteis
SELECT * FROM oc_users LIMIT 10;
SELECT COUNT(*) FROM oc_filecache;
SELECT pg_size_pretty(pg_database_size('nextcloud'));
```

### MySQL

```sql
-- Listar databases
SHOW DATABASES;

-- Usar database
USE nextcloud;

-- Listar tabelas
SHOW TABLES;

-- Ver estrutura de uma tabela
DESCRIBE oc_users;

-- Queries úteis
SELECT * FROM oc_users LIMIT 10;
SELECT COUNT(*) FROM oc_filecache;
SELECT 
    table_schema AS 'Database',
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)'
FROM information_schema.tables
WHERE table_schema = 'nextcloud';
```

## 🔒 Segurança

### Boas Práticas

1. **Nunca exponha o Aurora publicamente**
2. **Use sempre túnel SSM via bastion**
3. **Rotacione credenciais regularmente**
4. **Use Secrets Manager para armazenar senhas**
5. **Habilite SSL/TLS para conexões**
6. **Monitore acessos via CloudTrail**
7. **Use IAM Database Authentication quando possível**

### Conexão com SSL (PostgreSQL)

```bash
psql "host=localhost port=5433 dbname=nextcloud user=postgres sslmode=require"
```

### Conexão com SSL (MySQL)

```bash
mysql -h localhost -P 3307 -u admin -p --ssl-mode=REQUIRED nextcloud
```

## 📚 Recursos Adicionais

- [AWS RDS Aurora Documentation](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/)
- [AWS Systems Manager Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [MySQL Documentation](https://dev.mysql.com/doc/)

## 🆘 Suporte

Para problemas ou dúvidas:
1. Verifique os logs do SSM Agent
2. Verifique security groups e network ACLs
3. Confirme que o Aurora está no mesmo VPC que o bastion
4. Verifique as permissões IAM

---

**Última atualização:** 26/11/2025
