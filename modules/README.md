# Módulos Terraform - Nextcloud AWS

Este diretório contém os módulos Terraform reutilizáveis para a infraestrutura do Nextcloud na AWS.

## 📦 Módulos Disponíveis

### ✅ Implementados

#### 1. ALB (Application Load Balancer)
- **Status**: ✅ Implementado
- **Descrição**: Gerencia o Application Load Balancer, Target Groups, Listeners e Security Groups
- **Arquivos**: `main.tf`, `variables.tf`, `outputs.tf`, `README.md`

#### 2. ECS (Elastic Container Service)
- **Status**: ✅ Implementado
- **Descrição**: Gerencia o cluster ECS, services, task definitions e CloudWatch logs
- **Arquivos**: `main.tf`, `variables.tf`, `outputs.tf`, `README.md`

#### 3. Route53 (DNS Management)
- **Status**: ✅ Implementado
- **Descrição**: Gerencia registros DNS no Route53
- **Arquivos**: `main.tf`, `variables.tf`, `outputs.tf`, `README.md`

---

### 🚧 Em Desenvolvimento

#### 4. RDS (Relational Database Service)
- **Status**: 🚧 Planejado
- **Descrição**: Gerenciará o cluster RDS Aurora PostgreSQL
- **Recursos Planejados**:
  - RDS Cluster
  - RDS Instances
  - Subnet Groups
  - Parameter Groups
  - Security Groups

#### 5. EFS (Elastic File System)
- **Status**: 🚧 Planejado
- **Descrição**: Gerenciará o sistema de arquivos EFS para storage persistente
- **Recursos Planejados**:
  - EFS File System
  - Mount Targets
  - Access Points
  - Backup Policy

#### 6. ACM (AWS Certificate Manager)
- **Status**: 🚧 Planejado
- **Descrição**: Gerenciará certificados SSL/TLS
- **Recursos Planejados**:
  - ACM Certificates
  - Certificate Validation
  - DNS Records para validação

#### 7. Secrets Manager
- **Status**: 🚧 Planejado
- **Descrição**: Gerenciará secrets e credenciais
- **Recursos Planejados**:
  - Secrets
  - Secret Rotation
  - IAM Policies

#### 8. VPC (Virtual Private Cloud)
- **Status**: 🚧 Planejado
- **Descrição**: Gerenciará a VPC e componentes de rede
- **Recursos Planejados**:
  - VPC
  - Subnets (públicas e privadas)
  - Internet Gateway
  - NAT Gateway
  - Route Tables
  - Network ACLs

---

## 📖 Como Usar os Módulos

### Exemplo de Uso

```hcl
module "alb" {
  source = "../../modules/alb"
  
  name               = "nextcloud-alb"
  vpc_id             = var.vpc_id
  subnets            = var.public_subnets
  certificate_arn    = var.certificate_arn
  target_group_name  = "nextcloud-tg"
  
  tags = var.common_tags
}
```

### Estrutura de um Módulo

Cada módulo deve conter:

```
module-name/
├── main.tf          # Recursos principais
├── variables.tf     # Variáveis de entrada
├── outputs.tf       # Outputs do módulo
└── README.md        # Documentação do módulo
```

---

## 🔧 Desenvolvimento de Novos Módulos

Para criar um novo módulo:

1. Crie o diretório do módulo
2. Adicione os arquivos base (`main.tf`, `variables.tf`, `outputs.tf`)
3. Documente no `README.md`
4. Teste o módulo isoladamente
5. Integre no ambiente de produção

---

## 📚 Documentação

Para documentação detalhada de cada módulo, consulte o `README.md` dentro do diretório do módulo.

---

**Última atualização**: 22/11/2025  
**Versão**: 1.0.0
