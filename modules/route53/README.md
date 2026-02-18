# Módulo Route53 - DNS Management

## 📋 Descrição

Este módulo gerencia registros DNS no Amazon Route53 para o Nextcloud, criando um alias record que aponta para o Application Load Balancer.

## 🏗️ Recursos Criados

### 1. Route53 Record (Alias)
- **Type**: A Record (IPv4)
- **Alias**: Aponta para ALB
- **Evaluate Target Health**: Desabilitado por padrão
- **TTL**: Gerenciado automaticamente pelo AWS

## 📥 Variáveis de Entrada

| Nome | Tipo | Descrição | Obrigatório |
|------|------|-----------|-------------|
| `domain_name` | string | Nome do domínio (ex: nextcloud.example.com) | ✅ |
| `hosted_zone_id` | string | ID da hosted zone no Route53 | ✅ |
| `alb_dns_name` | string | DNS name do ALB | ✅ |
| `alb_zone_id` | string | Zone ID do ALB | ✅ |
| `tags` | map(string) | Tags para aplicar ao recurso | ❌ |

## 📤 Outputs

| Nome | Tipo | Descrição |
|------|------|-----------|
| `record_fqdn` | string | FQDN completo do registro DNS |
| `record_name` | string | Nome do registro DNS |

## 💡 Exemplo de Uso

### Uso Básico

```hcl
module "route53" {
  source = "../../modules/route53"
  
  domain_name     = "nextcloud.example.com"
  hosted_zone_id  = "Z0123456789ABCDEFGHIJ"
  alb_dns_name    = module.alb.alb_dns_name
  alb_zone_id     = module.alb.alb_zone_id
  
  tags = {
    Environment = "Production"
    Project     = "Nextcloud"
  }
}
```

### Uso com Data Source

```hcl
# Buscar hosted zone existente
data "aws_route53_zone" "main" {
  name         = "example.com"
  private_zone = false
}

module "route53" {
  source = "../../modules/route53"
  
  domain_name     = "nextcloud.${data.aws_route53_zone.main.name}"
  hosted_zone_id  = data.aws_route53_zone.main.zone_id
  alb_dns_name    = module.alb.alb_dns_name
  alb_zone_id     = module.alb.alb_zone_id
}
```

### Múltiplos Domínios

```hcl
# Domínio principal
module "route53_primary" {
  source = "../../modules/route53"
  
  domain_name     = "nextcloud.example.com"
  hosted_zone_id  = var.hosted_zone_id
  alb_dns_name    = module.alb.alb_dns_name
  alb_zone_id     = module.alb.alb_zone_id
}

# Domínio alternativo
module "route53_alt" {
  source = "../../modules/route53"
  
  domain_name     = "cloud.example.com"
  hosted_zone_id  = var.hosted_zone_id
  alb_dns_name    = module.alb.alb_dns_name
  alb_zone_id     = module.alb.alb_zone_id
}
```

## 🔧 Configuração Avançada

### Habilitar Health Check

Para habilitar avaliação de saúde do target:

```hcl
# Editar main.tf do módulo
resource "aws_route53_record" "nextcloud" {
  # ...
  
  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true  # Mudar para true
  }
}
```

### Adicionar Múltiplos Records

```hcl
# Record A (IPv4)
resource "aws_route53_record" "nextcloud_a" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"
  
  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = false
  }
}

# Record AAAA (IPv6)
resource "aws_route53_record" "nextcloud_aaaa" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "AAAA"
  
  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = false
  }
}
```

### Adicionar TXT Record (SPF, DKIM, etc)

```hcl
resource "aws_route53_record" "txt" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "TXT"
  ttl     = 300
  
  records = [
    "v=spf1 include:_spf.google.com ~all"
  ]
}
```

## 🔍 Verificação

### Verificar Propagação DNS

```bash
# Verificar via dig
dig nextcloud.example.com

# Verificar via nslookup
nslookup nextcloud.example.com

# Verificar via host
host nextcloud.example.com

# Verificar nameservers
dig NS example.com
```

### Verificar no Route53

```bash
# Listar hosted zones
aws route53 list-hosted-zones

# Listar records de uma zone
aws route53 list-resource-record-sets \
  --hosted-zone-id Z0123456789ABCDEFGHIJ

# Ver detalhes de um record específico
aws route53 list-resource-record-sets \
  --hosted-zone-id Z0123456789ABCDEFGHIJ \
  --query "ResourceRecordSets[?Name=='nextcloud.example.com.']"
```

### Testar Resolução

```bash
# Testar resolução DNS
curl -I http://nextcloud.example.com

# Testar com IP específico
curl -I http://nextcloud.example.com --resolve nextcloud.example.com:80:<ALB_IP>

# Verificar certificado SSL
openssl s_client -connect nextcloud.example.com:443 -servername nextcloud.example.com
```

## 📊 Custos

### Route53 Pricing

- **Hosted Zone**: $0.50/mês por zona
- **Queries**: $0.40 por milhão de queries (primeiros 1 bilhão)
- **Alias Queries**: Gratuitas para recursos AWS (ALB, CloudFront, etc)

### Exemplo de Custo

Para um site com 10 milhões de queries/mês:
- Hosted Zone: $0.50
- Queries: $4.00 (10M × $0.40/1M)
- **Total**: $4.50/mês

**Nota**: Alias records para ALB são gratuitos!

## 🔐 Segurança

### DNSSEC

Para habilitar DNSSEC:

```hcl
resource "aws_route53_key_signing_key" "main" {
  hosted_zone_id             = var.hosted_zone_id
  key_management_service_arn = aws_kms_key.dnssec.arn
  name                       = "nextcloud-ksk"
}

resource "aws_route53_hosted_zone_dnssec" "main" {
  hosted_zone_id = var.hosted_zone_id
  
  depends_on = [aws_route53_key_signing_key.main]
}
```

### CAA Records

Adicionar CAA records para controlar emissão de certificados:

```hcl
resource "aws_route53_record" "caa" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "CAA"
  ttl     = 300
  
  records = [
    "0 issue \"letsencrypt.org\"",
    "0 issuewild \"letsencrypt.org\"",
    "0 iodef \"mailto:security@example.com\""
  ]
}
```

## 🔄 Failover e Health Checks

### Health Check

```hcl
resource "aws_route53_health_check" "main" {
  fqdn              = var.domain_name
  port              = 443
  type              = "HTTPS"
  resource_path     = "/status.php"
  failure_threshold = 3
  request_interval  = 30
  
  tags = {
    Name = "nextcloud-health-check"
  }
}
```

### Failover Record

```hcl
# Primary
resource "aws_route53_record" "primary" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"
  
  set_identifier = "primary"
  failover_routing_policy {
    type = "PRIMARY"
  }
  
  health_check_id = aws_route53_health_check.main.id
  
  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}

# Secondary
resource "aws_route53_record" "secondary" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"
  
  set_identifier = "secondary"
  failover_routing_policy {
    type = "SECONDARY"
  }
  
  alias {
    name                   = var.secondary_alb_dns_name
    zone_id                = var.secondary_alb_zone_id
    evaluate_target_health = true
  }
}
```

## 🐛 Troubleshooting

### DNS não resolve

```bash
# Verificar nameservers da zona
aws route53 get-hosted-zone --id Z0123456789ABCDEFGHIJ

# Verificar se domínio aponta para nameservers corretos
dig NS example.com

# Testar resolução direta nos nameservers da AWS
dig @ns-123.awsdns-12.com nextcloud.example.com
```

### Propagação lenta

```bash
# Verificar TTL do record
dig nextcloud.example.com +noall +answer

# Limpar cache DNS local
# Linux
sudo systemd-resolve --flush-caches

# macOS
sudo dscacheutil -flushcache

# Windows
ipconfig /flushdns
```

### Alias não funciona

```bash
# Verificar se ALB existe
aws elbv2 describe-load-balancers --names <ALB_NAME>

# Verificar zone ID do ALB
aws elbv2 describe-load-balancers \
  --names <ALB_NAME> \
  --query 'LoadBalancers[0].CanonicalHostedZoneId'

# Verificar record no Route53
aws route53 list-resource-record-sets \
  --hosted-zone-id <ZONE_ID> \
  --query "ResourceRecordSets[?Name=='nextcloud.example.com.']"
```

## 📚 Referências

- [AWS Route53 Documentation](https://docs.aws.amazon.com/route53/)
- [Route53 Alias Records](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resource-record-sets-choosing-alias-non-alias.html)
- [Route53 Health Checks](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/dns-failover.html)
- [DNSSEC in Route53](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/dns-configuring-dnssec.html)

## 📝 Changelog

### v1.0.0 (2025-11-18)
- ✅ Criação inicial do módulo
- ✅ Suporte a alias records
- ✅ Integração com ALB

---

**Versão**: 1.0.0  
**Última atualização**: 18/11/2025
