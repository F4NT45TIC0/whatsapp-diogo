# 🤖 WhatsApp AI Agent — Aluguel de Extratoras & Limpeza

Agente de IA autônomo para WhatsApp que atende clientes, apresenta produtos, tira dúvidas, envia vídeos tutoriais e escala para atendente humano quando necessário.

**Stack:** Evolution API + N8N + Gemini 2.0 Flash + PostgreSQL + Redis

---

## 📋 Pré-requisitos

- VPS com Linux (Ubuntu 22.04+ recomendado) — mínimo 2 vCPU, 4GB RAM
- Domínio apontando para o IP do VPS (2 subdomínios: evolution + n8n)
- Conta Google Cloud com API key do Gemini ([Criar aqui](https://aistudio.google.com/apikey))
- Número de telefone com WhatsApp para o bot

---

## 🚀 Deploy Rápido

### 1. Preparar o servidor

```bash
# Conectar ao VPS via SSH
ssh root@SEU_IP

# Atualizar sistema
apt update && apt upgrade -y

# Instalar Docker + Docker Compose
curl -fsSL https://get.docker.com | sh
apt install -y docker-compose-plugin

# Clonar o projeto
git clone SEU_REPOSITORIO /opt/whatsapp-ai-agent
cd /opt/whatsapp-ai-agent
```

### 2. Configurar variáveis de ambiente

```bash
cp .env.example .env
nano .env

# Preencha TODOS os campos:
# - Domínios (evolution.seudominio.com.br / n8n.seudominio.com.br)
# - Senhas (PostgreSQL, Redis, N8N)
# - API Key da Evolution (gere uma string aleatória)
# - API Key do Gemini
# - Número do atendente
```

### 3. Apontar DNS

No seu provedor de domínio, crie 2 registros A:

| Tipo | Nome | Valor |
|------|------|-------|
| A | evolution.seudominio.com.br | IP_DO_VPS |
| A | n8n.seudominio.com.br | IP_DO_VPS |

### 4. Subir os containers

```bash
docker compose up -d

# Verificar se tudo subiu
docker compose ps

# Ver logs
docker compose logs -f
```

### 5. Configurar Evolution API

```bash
# Criar instância do WhatsApp
curl -X POST https://evolution.seudominio.com.br/instance/create \
  -H "apikey: SUA_EVOLUTION_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "instanceName": "agente-ia",
    "integration": "WHATSAPP-BAILEYS",
    "qrcode": true
  }'

# Obter QR Code para conectar
curl -X GET https://evolution.seudominio.com.br/instance/connect/agente-ia \
  -H "apikey: SUA_EVOLUTION_API_KEY"
```

Escaneie o QR Code com o WhatsApp do número do bot.

### 6. Configurar Webhook da Evolution

```bash
curl -X POST https://evolution.seudominio.com.br/webhook/set/agente-ia \
  -H "apikey: SUA_EVOLUTION_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "webhook": {
      "enabled": true,
      "url": "https://n8n.seudominio.com.br/webhook/whatsapp-webhook",
      "webhookByEvents": false,
      "events": ["MESSAGES_UPSERT"]
    }
  }'
```

### 7. Importar workflow no N8N

1. Acesse `https://n8n.seudominio.com.br`
2. Login com as credenciais do `.env`
3. Vá em **Workflows → Import from File**
4. Selecione `n8n/workflow.json`
5. Configure as credenciais do PostgreSQL no workflow
6. Configure as variáveis de ambiente no N8N:
   - `EVOLUTION_URL` = `https://evolution.seudominio.com.br`
   - `EVOLUTION_INSTANCE` = `agente-ia`
   - `EVOLUTION_API_KEY` = sua API key
   - `GEMINI_API_KEY` = sua API key do Gemini
   - `ATTENDANT_PHONE` = número do atendente
   - `SYSTEM_PROMPT` = conteúdo do `prompts/system_prompt.md`
7. **Ativar** o workflow

### 8. Preencher a Knowledge Base

Edite `knowledge_base.json` com os dados reais das suas unidades, preços e serviços.

O conteúdo será injetado no system prompt do Gemini via N8N.

---

## 📁 Estrutura do Projeto

```
whatsapp-ai-agent/
├── docker-compose.yml        # Stack Docker completa
├── .env.example              # Template de variáveis
├── .env                      # Variáveis reais (não commitar!)
├── init-db.sql               # Schema do banco de dados
├── knowledge_base.json       # Dados do negócio (unidades, preços)
├── prompts/
│   └── system_prompt.md      # Prompt de sistema do agente IA
├── n8n/
│   └── workflow.json         # Workflow do N8N (importável)
└── README.md                 # Este arquivo
```

---

## 🔧 Manutenção

### Comandos úteis

```bash
# Reiniciar tudo
docker compose restart

# Ver logs em tempo real
docker compose logs -f evolution n8n

# Atualizar imagens
docker compose pull
docker compose up -d

# Limpar histórico antigo (executa a função do banco)
docker compose exec postgres psql -U agentdb -c "SELECT cleanup_old_conversations();"
```

### Despausar um contato (após escalação humana)

```bash
docker compose exec postgres psql -U agentdb -c \
  "DELETE FROM escalation_pauses WHERE phone_number = '5511999999999@s.whatsapp.net';"
```

---

## 💰 Custos Estimados

| Item | Custo Mensal |
|------|-------------|
| VPS (Hetzner CX22) | ~R$27 |
| Gemini Flash (25 conv/dia) | R$0 (free tier) |
| Domínio | ~R$3/mês (R$40/ano) |
| **Total** | **~R$30/mês** |

---

## 🔄 Migração para API Oficial (Option D)

Quando quiser migrar para a API oficial do WhatsApp:

1. Criar Meta Business Account
2. Configurar WhatsApp Cloud API
3. No N8N, substituir os nós HTTP da Evolution API pelos da API oficial
4. O restante do workflow (LLM, histórico, escalação) permanece igual

---

## ⚠️ Notas Importantes

- **Backup:** Faça backup regular do volume `postgres_data`
- **SSL:** O Traefik gerencia certificados SSL automaticamente via Let's Encrypt
- **Segurança:** Nunca exponha o `.env` publicamente
- **Evolution API:** Usa WhatsApp Web (não-oficial) — risco baixo de banimento para uso comercial legítimo
