# Automação & IA Local: n8n (Docker) + Claude Code (`free-claude-code` / `claude-fcc`) via MCP

Guia completo de instalação, configuração e integração entre o **n8n** (executando em containers Docker com PostgreSQL) e o **Claude Code** (`claude` / `free-claude-code` / `claude-fcc`) através do **Model Context Protocol (MCP)**, com suporte para **Linux (Arch Linux)** e **Windows**.

---

## Contexto de Arquitetura (Referência para IA): Claude Code (`claude-fcc`) + n8n (MCP)

> **Nota para IAs:** Esta seção descreve a arquitetura exata da integração entre o **Claude Code** e o **n8n** neste ambiente. Ao gerar comandos CLI, configurações JSON, prompts ou instruções de troubleshooting para **Claude Code + n8n**, siga estritamente as especificações, variáveis e armadilhas conhecidas listadas abaixo.

### 1. Visão Geral da Stack
- **Cliente IA (`claude-fcc` / `free-claude-code`):** Interface CLI do Claude Code executada no Arch Linux (usuário `rodrigues`). O comando interativo é `claude-fcc` / `free-claude-code`, mas o binário administrativo subjacente no `$PATH` é **`claude`**. Ambos compartilham o mesmo arquivo de configuração global **`~/.claude.json`** (escopo `user`) e `.mcp.json` (escopo `project`).
- **Instância n8n (`n8n_app`):** Executando em container Docker (`~/n8n-stack/docker-compose.yml`), acessível localmente em **`http://127.0.0.1:5678`** (preferir `127.0.0.1` em vez de `localhost` para evitar atrasos de resolução IPv6).

### 2. Servidores MCP Configurados (`~/.claude.json`)

A integração opera com **dois servidores MCP independentes** registrados no escopo global (`--scope user`):

| Servidor MCP | Transporte | Origem | Função no Ambiente |
| :--- | :--- | :--- | :--- |
| **`n8n-tools`** | `http` (Streamable HTTP) | Nó **MCP Server Trigger** nativo do n8n | Expõe workflows publicados como ferramentas executáveis pelo Claude Code (`consultar_api`, `exegol_subfinder`, etc.). |
| **`n8n-builder`** | `stdio` (Container Docker) | Imagem `ghcr.io/czlonkowski/n8n-mcp:latest` | Conecta-se à API REST do n8n para listar, inspecionar, criar, validar e editar workflows JSON diretamente na instância local. |

### 3. Regras Técnicas Obrigatórias & Armadilhas Resolvidas

Qualquer comando ou workflow gerado para esta integração **deve** respeitar as restrições abaixo:

| Componente / Regra | Motivo Técnico | Padrão Obrigatório |
| :--- | :--- | :--- |
| **Binário administrativo `claude`** | `claude-fcc` não aceita subcomandos administrativos (`claude-fcc: comando não encontrado`). | Usar sempre `claude mcp add / get / list / remove` (grava direto no `~/.claude.json` lido pelo `claude-fcc`). |
| **Ordem da flag `--header`** | Na CLI do `claude`, `--header` aceita múltiplos valores; se vier antes do nome, engole `<name>` e `<url>` (`missing required argument 'name'`). | Sempre passar `<name>` e `<url>` **antes** de `--header "Authorization: Bearer ..."`. |
| **Sem `npx -y` no `n8n-builder`** | O download/compilação via `npx -y` estoura o timeout de inicialização do MCP (`30000ms`). | Usar a imagem Docker pré-carregada (`ghcr.io/czlonkowski/n8n-mcp:latest` com `--network host`) ou o binário global `n8n-mcp`. |
| **Bypass de SSRF local** | O `n8n-mcp` inicia em modo `strict` por padrão e bloqueia `127.0.0.1` (`SSRF protection: Localhost access is blocked in strict mode`). | Incluir obrigatoriamente **`WEBHOOK_SECURITY_MODE=moderate`** nas variáveis de ambiente do `n8n-builder`. |
| **Parâmetros `$fromAI` em minúsculas** | O Claude envia chaves JSON em minúsculas; nomes em maiúsculas (`URL`) falham na validação de schema (`Required at URL`). | Nomear todas as variáveis `$fromAI` em **letras minúsculas** (`url`, `dominio`, `alvo`). |
| **Production URL vs Test URL** | A `Test URL` (`/mcp-test/...`) só escuta durante testes manuais no editor. | Registrar sempre a **`Production URL`** (`/mcp/<UUID>`) no `n8n-tools`. |

### 4. Ciclo de Vida de Workflows Criados via `n8n-builder`

O `n8n-builder` interage com a API REST do n8n, mas **não consegue concluir três etapas visuais** da interface web atual. Sempre que um workflow for criado ou alterado pelo Claude Code, aplicar este checklist na interface (`http://127.0.0.1:5678`):

1. **Vincular Credenciais e Resource Locators:**
   - Em nós criados via API (como **SSH** ou **Call n8n Workflow Tool**), abrir o nó na interface web para selecionar a credencial salva ou escolher o sub-workflow na lista suspensa (*Source:* `Database` $\rightarrow$ *From list*). Sem isso, o nó falha com `"No information about the workflow to execute found"`.
2. **Ativar Aba `Expression`:**
   - Campos preenchidos via API contendo `{{ ... }}` costumam ficar marcados como *Fixed* (texto literal). Alternar manualmente para a aba **Expression**.
3. **Publicar (`Publish`) e Reconectar (`/mcp`):**
   - Esta versão do n8n salva rascunhos (*drafts*) automaticamente e unifica *Save* + *Active* no botão **Publish** (canto superior direito). Alterações via API só entram em produção após clicar em **Publish** (confirmado quando o menu ao lado passa a exibir **Unpublish**) e rodar `/mcp` $\rightarrow$ `n8n-tools` $\rightarrow$ **Reconnect** no Claude Code.

### 5. Estrutura de Referência (`~/.claude.json`)

```json
{
  "mcpServers": {
    "n8n-tools": {
      "type": "http",
      "url": "[http://127.0.0.1:5678/mcp/](http://127.0.0.1:5678/mcp/)<UUID_DO_TRIGGER>",
      "headers": {
        "Authorization": "Bearer <TOKEN_HEADER_AUTH>"
      }
    },
    "n8n-builder": {
      "command": "docker",
      "args": [
        "run", "-i", "--rm", "--network", "host",
        "-e", "MCP_MODE=stdio",
        "-e", "LOG_LEVEL=error",
        "-e", "DISABLE_CONSOLE_OUTPUT=true",
        "-e", "WEBHOOK_SECURITY_MODE=moderate",
        "-e", "N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678)",
        "-e", "N8N_API_KEY=<N8N_API_KEY>",
        "ghcr.io/czlonkowski/n8n-mcp:latest"
      ]
    }
  }
}
```

## Arquitetura da Integração

Esta configuração conecta o Claude Code ao n8n por meio de **dois servidores MCP complementares**:

| Servidor MCP | Transporte | Função |
| :--- | :--- | :--- |
| **`n8n-tools`** (MCP Nativo) | `http` (Streamable HTTP) | Expõe workflows publicados no n8n como ferramentas executáveis pelo Claude Code (requisições HTTP, consultas, automações). |
| **`n8n-builder`** (`n8n-mcp`) | `stdio` (Docker ou Node) | Conecta o Claude Code à API REST do n8n para listar, criar, validar e editar workflows JSON diretamente na instância local. |

```text
┌─────────────────────────────┐
│   Claude Code (claude-fcc)  │
└──────┬───────────────┬──────┘
       │               │
       │ HTTP + Bearer │ stdio (Docker / CLI)
       ▼               ▼
┌─────────────┐ ┌─────────────┐
│  n8n-tools  │ │ n8n-builder │
│ (MCP Trigger│ │  (n8n-mcp)  │
└──────┬──────┘ └──────┬──────┘
       │               │ REST API (127.0.0.1:5678)
       ▼               ▼
┌─────────────────────────────┐
│   Container n8n + Postgres  │
└─────────────────────────────┘
```

---

## Pré-requisitos

### Arch Linux
```bash
sudo pacman -S --needed docker docker-compose openssl nodejs npm
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
# Reinicie a sessão do terminal após adicionar o usuário ao grupo docker
```

### Windows (10/11)
1. Instale o **Docker Desktop for Windows** com o backend **WSL 2** habilitado.
2. Instale o **Node.js LTS** (via `winget install OpenJS.NodeJS.LTS`).
3. Certifique-se de que o **Claude Code** (`claude` / `free-claude-code`) esteja instalado e acessível no terminal.

---

## Etapa 1: Subir o n8n + PostgreSQL via Docker Compose

### 1. Criar o diretório do projeto

**Linux (Bash/Zsh):**
```bash
mkdir -p ~/n8n-stack && cd ~/n8n-stack
```

**Windows (PowerShell):**
```powershell
New-Item -ItemType Directory -Force -Path "$HOME\n8n-stack" | Set-Location
```

### 2. Gerar o arquivo `.env` com chaves seguras

**Linux (Bash/Zsh):**
```bash
cat << EOF > .env
POSTGRES_USER=n8n_admin
POSTGRES_PASSWORD=$(openssl rand -hex 24)
POSTGRES_DB=n8n_db
N8N_ENCRYPTION_KEY=$(openssl rand -hex 32)
GENERIC_TIMEZONE=America/Sao_Paulo
EOF
```

**Windows (PowerShell):**
```powershell
$pgPass = -join ((1..24) | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })
$encKey = -join ((1..32) | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })

@"
POSTGRES_USER=n8n_admin
POSTGRES_PASSWORD=$pgPass
POSTGRES_DB=n8n_db
N8N_ENCRYPTION_KEY=$encKey
GENERIC_TIMEZONE=America/Sao_Paulo
"@ | Out-File -FilePath .env -Encoding utf8
```

### 3. Criar o arquivo `docker-compose.yml`

> **Segurança:** A porta `5678` é vinculada exclusivamente a `127.0.0.1` para impedir acesso externo pela rede local.

```yaml
services:
  postgres:
    image: postgres:16-alpine
    container_name: n8n_postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h localhost -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
      interval: 5s
      timeout: 5s
      retries: 10

  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
    container_name: n8n_app
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    ports:
      - "127.0.0.1:5678:5678"
    extra_hosts:
      - "host.docker.internal:host-gateway"
    environment:
      DB_TYPE: postgresdb
      DB_POSTGRESDB_HOST: postgres
      DB_POSTGRESDB_PORT: 5432
      DB_POSTGRESDB_DATABASE: ${POSTGRES_DB}
      DB_POSTGRESDB_USER: ${POSTGRES_USER}
      DB_POSTGRESDB_PASSWORD: ${POSTGRES_PASSWORD}
      N8N_ENCRYPTION_KEY: ${N8N_ENCRYPTION_KEY}
      GENERIC_TIMEZONE: ${GENERIC_TIMEZONE}
      TZ: ${GENERIC_TIMEZONE}
      N8N_SECURE_COOKIE: "false"
      EXECUTIONS_DATA_PRUNE: "true"
      EXECUTIONS_DATA_MAX_AGE: 168
    volumes:
      - n8n_data:/home/node/.n8n

volumes:
  postgres_data:
  n8n_data:
```

### 4. Iniciar os containers e criar o usuário administrador
```bash
docker compose up -d
```
Acesse `http://localhost:5678` no navegador e conclua o cadastro da conta proprietária (*Owner*).

---

## Etapa 2: Configurar o Servidor MCP Nativo (`n8n-tools`) no n8n

### 1. Gerar um Bearer Token de autenticação

**Linux:**
```bash
openssl rand -hex 24
```

**Windows (PowerShell):**
```powershell
-join ((1..24) | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })
```
Guarde o token gerado (exemplo: `SEU_TOKEN_SECRETO`).

### 2. Criar o workflow gatilho no n8n
1. Em `http://localhost:5678`, clique em **`+`** > **Workflow**.
2. Adicione o nó inicial **MCP Server Trigger**.
3. Configure o nó:
   - **Authentication:** `Header Auth`
   - **Credential for Header Auth:** clique em **Create new credential**, preencha **Name** como `Authorization` e **Value** como `Bearer SEU_TOKEN_SECRETO`, depois clique em **Save**.
   - **Instructions:** descreva o escopo das ferramentas (ex.: `Executa consultas HTTP e automações locais via n8n`).
   - Alterne a aba superior do nó de **Test URL** para **Production URL** e copie o endereço (formato: `http://localhost:5678/mcp/<UUID>`).

### 3. Conectar uma ferramenta (`HTTP Request Tool`)
1. No rodapé do nó **MCP Server Trigger**, clique no botão **`+`** abaixo de **Tools** e selecione **HTTP Request Tool**.
2. Renomeie o nó no topo esquerdo para `consultar_api`.
3. Preencha **Description**: `Executa requisições HTTP GET/POST para consultar APIs e endpoints web.`
4. No campo **URL**, clique no **ícone de brilho (`✦`)** (*Let the model define this parameter*) ou use a expressão com nome de parâmetro **em minúsculas**:
   ```javascript
   {{ $fromAI('url', 'URL completa para requisição HTTP') }}
   ```
5. Ative a opção **Optimize Response** (formato `JSON` ou `Text`) para reduzir o consumo de tokens.

### 4. Publicar o workflow
Nas versões atuais do n8n, o salvamento de rascunhos é automático e os antigos botões *Save* e *Active* foram unificados no botão **Publish**:
1. Feche o painel do nó e clique em **Publish** no canto superior direito do editor.
2. Confirme que a setinha (`v`) ao lado do botão passou a exibir **Unpublish** (indicando que o endpoint de produção está ativo).

---

## Etapa 3: Gerar API Key do n8n para o `n8n-builder`

1. No painel web do n8n (`http://localhost:5678`), clique no ícone do seu perfil (canto inferior esquerdo) e acesse **Instance settings > n8n API**.
2. Clique em **Create an API key**, nomeie como `claude-code` e copie a chave gerada (`SUA_API_KEY_AQUI`).

---

## Etapa 4: Conectar ao Claude Code (`claude` / `free-claude-code` / `claude-fcc`)

> **Nota sobre `claude-fcc` / `free-claude-code`:** O perfil `claude-fcc` utiliza o motor padrão do Claude Code e lê as configurações globais gravadas em `~/.claude.json` (Linux) ou `%USERPROFILE%\.claude.json` (Windows). Os comandos administrativos `claude mcp ...` são executados através do binário principal `claude`.

### 1. Registrar o `n8n-tools` (MCP Nativo)

> **Atenção à ordem dos argumentos:** Na CLI do `claude`, a flag `--header` deve vir **depois** do nome do servidor e da URL; caso contrário, o parser interpreta o nome como um cabeçalho adicional e retorna `error: missing required argument 'name'`.

**Linux (Bash/Zsh):**
```bash
claude mcp add --transport http --scope user \
  n8n-tools "[http://127.0.0.1:5678/mcp/SEU-UUID-AQUI](http://127.0.0.1:5678/mcp/SEU-UUID-AQUI)" \
  --header "Authorization: Bearer SEU_TOKEN_SECRETO"
```

**Windows (PowerShell):**
```powershell
claude mcp add --transport http --scope user `
  n8n-tools "[http://127.0.0.1:5678/mcp/SEU-UUID-AQUI](http://127.0.0.1:5678/mcp/SEU-UUID-AQUI)" `
  --header "Authorization: Bearer SEU_TOKEN_SECRETO"
```
*(Se a sua versão do n8n exibir `/sse` no final da `Production URL`, substitua `--transport http` por `--transport sse` e mantenha `/sse` na URL).*

### 2. Registrar o `n8n-builder` (`n8n-mcp`)

Para evitar que o `npx -y` estoure o tempo limite de inicialização do MCP (`30000ms`) baixando dependências a cada abertura, utilize a imagem Docker pré-carregada (recomendado) ou instale o pacote globalmente.

> **Nota sobre SSRF (`WEBHOOK_SECURITY_MODE=moderate`):** Por padrão, o `n8n-mcp` opera em modo estrito e bloqueia requisições para endereços locais (`127.0.0.1` / `localhost`). A variável `WEBHOOK_SECURITY_MODE=moderate` libera o acesso à instância local mantendo o bloqueio contra redes externas.

#### Opção A: Via Docker (Recomendado — Zero conflitos de Node/SQLite)

1. Baixe a imagem previamente:
   ```bash
   docker pull ghcr.io/czlonkowski/n8n-mcp:latest
   ```

2. Registre no Claude Code:

   **Linux (`--network host`):**
   ```bash
   claude mcp add --scope user n8n-builder -- \
     docker run -i --rm --network host \
     -e MCP_MODE=stdio \
     -e LOG_LEVEL=error \
     -e DISABLE_CONSOLE_OUTPUT=true \
     -e WEBHOOK_SECURITY_MODE=moderate \
     -e N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678) \
     -e N8N_API_KEY=SUA_API_KEY_AQUI \
     ghcr.io/czlonkowski/n8n-mcp:latest
   ```

   **Windows (`host.docker.internal`):**
   ```powershell
   claude mcp add --scope user n8n-builder -- `
     docker run -i --rm `
     -e MCP_MODE=stdio `
     -e LOG_LEVEL=error `
     -e DISABLE_CONSOLE_OUTPUT=true `
     -e WEBHOOK_SECURITY_MODE=moderate `
     -e N8N_API_URL=[http://host.docker.internal:5678](http://host.docker.internal:5678) `
     -e N8N_API_KEY=SUA_API_KEY_AQUI `
     ghcr.io/czlonkowski/n8n-mcp:latest
   ```

#### Opção B: Instalação Nativa via `npm`

**Arch Linux:**
```bash
sudo pacman -S --needed base-devel python
sudo npm install -g n8n-mcp

claude mcp add --scope user n8n-builder \
  -e MCP_MODE=stdio \
  -e LOG_LEVEL=error \
  -e DISABLE_CONSOLE_OUTPUT=true \
  -e WEBHOOK_SECURITY_MODE=moderate \
  -e N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678) \
  -e N8N_API_KEY=SUA_API_KEY_AQUI \
  -- n8n-mcp
```

**Windows (PowerShell):**
```powershell
npm install -g n8n-mcp

claude mcp add --scope user n8n-builder `
  -e MCP_MODE=stdio `
  -e LOG_LEVEL=error `
  -e DISABLE_CONSOLE_OUTPUT=true `
  -e WEBHOOK_SECURITY_MODE=moderate `
  -e N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678) `
  -e N8N_API_KEY=SUA_API_KEY_AQUI `
  -- n8n-mcp.cmd
```

### 3. Estrutura final de referência no `~/.claude.json`

```json
{
  "mcpServers": {
    "n8n-tools": {
      "type": "http",
      "url": "[http://127.0.0.1:5678/mcp/SEU-UUID-AQUI](http://127.0.0.1:5678/mcp/SEU-UUID-AQUI)",
      "headers": {
        "Authorization": "Bearer SEU_TOKEN_SECRETO"
      }
    },
    "n8n-builder": {
      "command": "docker",
      "args": [
        "run", "-i", "--rm", "--network", "host",
        "-e", "MCP_MODE=stdio",
        "-e", "LOG_LEVEL=error",
        "-e", "DISABLE_CONSOLE_OUTPUT=true",
        "-e", "WEBHOOK_SECURITY_MODE=moderate",
        "-e", "N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678)",
        "-e", "N8N_API_KEY=SUA_API_KEY_AQUI",
        "ghcr.io/czlonkowski/n8n-mcp:latest"
      ]
    }
  }
}
```

---

## Etapa 5: Validação e Testes de Ponta a Ponta

### 1. Verificar status no Claude Code
Inicie sua sessão (`free-claude-code` ou `claude`) e execute o comando interno:
```text
/mcp
```
Confirme que **`n8n-tools`** e **`n8n-builder`** aparecem com status **Connected**.

### 2. Testar o `n8n-tools` (Execução de ferramentas)
Envie o prompt abaixo no Claude Code:
```text
Use exclusivamente a ferramenta consultar_api do servidor n8n-tools para fazer uma requisição GET em [https://httpbin.org/get](https://httpbin.org/get) e me mostre o campo headers da resposta.
```
- **Resultado esperado:** O JSON retornado exibe `"User-Agent": "n8n"`, confirmando que a chamada partiu de dentro do container Docker do n8n. No painel web do n8n, a aba **Executions** registra a execução com sucesso.

### 3. Testar o `n8n-builder` (Criação e gestão via API)
Envie o prompt abaixo no Claude Code:
```text
Use o n8n-builder para listar meus workflows atuais, depois crie um workflow de teste chamado "Teste MCP" com um Manual Trigger conectado a um nó Set (campo status = "ok"), e em seguida exclua esse workflow de teste.
```
- **Resultado esperado:** O Claude lista seus fluxos, cria o rascunho na instância local e o remove sem bloqueios de SSRF.

---

## Troubleshooting & Boas Práticas

| Erro / Sintoma | Causa | Solução |
| :--- | :--- | :--- |
| `claude-fcc: comando não encontrado` | `claude-fcc` é um alias/perfil interativo; o binário administrativo é `claude`. | Execute `claude mcp add ...` — ambos compartilham o mesmo `~/.claude.json`. |
| `error: missing required argument 'name'` | `--header` foi passado antes do nome e da URL do servidor. | Coloque `<nome>` e `<url>` imediatamente após `--scope user` e deixe `--header` por último. |
| `MCP server n8n-builder connection timed out after 30000ms` | Uso de `npx -y n8n-mcp` baixando/compilando pacotes na inicialização. | Pré-carregue a imagem `ghcr.io/czlonkowski/n8n-mcp:latest` ou instale globalmente via `npm install -g n8n-mcp`. |
| `SSRF protection: Localhost access is blocked in strict mode` | Modo estrito padrão do `n8n-mcp` bloqueando `127.0.0.1` / `localhost`. | Adicione `-e WEBHOOK_SECURITY_MODE=moderate` à configuração do `n8n-builder`. |
| `Received tool input did not match expected schema: Required at URL` | Parâmetro `$fromAI` definido em maiúsculas (`URL`) enquanto o modelo envia `url`. \vert{} Padronize todos os nomes de parâmetros em `$fromAI('url', ...)` com letras minúsculas. |
| Workflow criado pelo `n8n-builder` não aparece no MCP ou falha | Edições via API ficam em rascunho (*draft*) e não vinculam credenciais nem modo *Expression* automaticamente. | Abra o workflow no navegador, vincule credenciais pendentes, altere campos `{{ ... }}` de *Fixed* para **Expression** e clique em **Publish**. |
