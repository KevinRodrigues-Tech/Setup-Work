# Ecossistema Claude FCC (`free-claude-code`): Claude Code, Claude Desktop, MCPs & Skills

Guia completo de arquitetura, configuração e operação do ambiente **Claude FCC (`free-claude-code`)** no **Linux (Arch Linux)** e **Windows**, detalhando o funcionamento do proxy/launcher, as diferenças entre **Claude Code FCC** e **Claude Desktop FCC**, o gerenciamento de servidores **MCP (Model Context Protocol)** e a criação de **Skills (`SKILL.md`)**.

---

## 1. O que é o `claude-fcc` (`free-claude-code`)?

O **`claude-fcc`** (também invocado como `free-claude-code`) é uma camada de inicialização e roteamento de API que permite executar os clientes oficiais da Anthropic (**Claude Code** no terminal e **Claude Desktop** em interface gráfica) direcionando as requisições para um provedor/gateway compatível com o formato de mensagens da Anthropic (`ANTHROPIC_BASE_URL` + chaves/modelos mapeados como Sonnet, Haiku, Opus e variantes).

Na prática, ele atua como um **adaptador transparente**:
- **Preserva 100% dos recursos nativos:** *Tool Calling* (chamada de ferramentas), edição cirúrgica de arquivos, execução de comandos no shell, subagentes, servidores MCP e sistema de Skills funcionam exatamente como no cliente oficial.
- **Separação entre Launcher e Binário Administrativo:** O comando `claude-fcc` (ou `free-claude-code`) injeta as variáveis de ambiente de roteamento e abre a sessão interativa, enquanto o binário subjacente **`claude`** continua sendo o executável oficial responsável pelos subcomandos administrativos (`claude mcp add`, `claude mcp list`, `claude --version`).

```text
┌────────────────────────────────────────────────────────────────┐
│                  Camada de Interface (Clientes)                │
│  ┌──────────────────────────┐  ┌────────────────────────────┐  │
│  │  Claude Code (claude-fcc)│  │   Claude Desktop (FCC)     │  │
│  │  Terminal / CLI Agêntico │  │   Interface Gráfica (GUI)  │  │
│  └────────────┬─────────────┘  └─────────────┬──────────────┘  │
└───────────────┼──────────────────────────────┼─────────────────┘
                │                              │
                ▼                              ▼
┌────────────────────────────────────────────────────────────────┐
│              Gateway / Roteamento FCC (API Proxy)              │
│       (ANTHROPIC_BASE_URL + Mapeamento de Modelos)             │
└───────────────┬──────────────────────────────┬─────────────────┘
                │                              │
                ▼                              ▼
┌───────────────────────────────┐ ┌──────────────────────────────┐
│   Camada de Ação (MCPs)       │ │  Camada de Metodologia       │
│  • n8n-tools (HTTP / Bearer)  │ │  • Skills (~/.claude/skills) │
│  • n8n-builder (stdio/Docker) │ │  • Memória (CLAUDE.md)       │
│  • Exegol / APIs / Filesystem │ │  • Playbooks & SOPs          │
└───────────────────────────────┘ └──────────────────────────────┘
```

---

## 2. Claude Code FCC vs. Claude Desktop FCC

Embora ambos utilizem os mesmos modelos roteados pelo FCC, cada cliente possui um propósito operacional e arquivos de configuração distintos.

### Comparativo Operacional

| Característica | Claude Code (`claude-fcc`) | Claude Desktop (`FCC`) |
| :--- | :--- | :--- |
| **Interface** | Terminal (CLI interativo e modo headless `-p`) | Aplicação Gráfica (GUI Desktop) |
| **Ponto Forte** | Engenharia de software, automação via shell, Git, Docker, pipelines de pentest e edição de múltiplos arquivos. | Análise visual (imagens/PDFs), planejamento arquitetural, geração de documentos e chat interativo. |
| **Configuração de MCP** | `~/.claude.json` (global) ou `.mcp.json` (projeto) | `claude_desktop_config.json` |
| **Transportes MCP Nativos** | `stdio`, `http` (Streamable HTTP) e `sse` | `stdio` nativo (endpoints `http`/`sse` usam ponte `mcp-remote`) |
| **Suporte a Skills** | Nativo via `~/.claude/skills/` e `.claude/skills/` | Nativo via catálogo de Skills / arquivos `SKILL.md` |
| **Subagentes & Bash** | Executa comandos locais diretamente no host/containers | Depende de servidores MCP externos para agir no sistema |

### Caminhos dos Arquivos de Configuração

#### Arch Linux
- **Claude Code (MCPs globais e estado):** `~/.claude.json`
- **Claude Code (Settings, Memória e Skills):** `~/.claude/settings.json`, `~/.claude/CLAUDE.md`, `~/.claude/skills/`
- **Claude Desktop (MCPs e preferências):** `~/.config/Claude/claude_desktop_config.json`

#### Windows (10/11)
- **Claude Code (MCPs globais e estado):** `%USERPROFILE%\.claude.json`
- **Claude Code (Settings, Memória e Skills):** `%USERPROFILE%\.claude\settings.json`, `%USERPROFILE%\.claude\CLAUDE.md`, `%USERPROFILE%\.claude\skills\`
- **Claude Desktop (MCPs e preferências):** `%APPDATA%\Claude\claude_desktop_config.json`

> **Regra de Ouro na CLI:** Nunca tente rodar `claude-fcc mcp add ...` (retornará `comando não encontrado`). Utilize sempre o binário oficial **`claude mcp ...`** — ele grava diretamente no `~/.claude.json`, que é lido automaticamente quando você inicia o `claude-fcc`.

---

## 3. Model Context Protocol (MCP)

O **MCP** é o padrão aberto que conecta o Claude a ferramentas externas, APIs locais, bancos de dados e containers. No ecossistema FCC, os servidores MCP são divididos por **tipo de transporte** e **escopo**.

### Tipos de Transporte

1. **`stdio` (Standard Input/Output):**
   - O cliente inicia um processo local ou container Docker em segundo plano e conversa via entrada/saída padrão.
   - *Exemplo no ambiente:* **`n8n-builder`** rodando via imagem Docker `ghcr.io/czlonkowski/n8n-mcp:latest`.
2. **`http` (Streamable HTTP) e `sse` (Server-Sent Events):**
   - O cliente conecta-se a um servidor web já em execução (local ou remoto) usando URL e cabeçalhos de autenticação (`Authorization: Bearer ...`).
   - *Exemplo no ambiente:* **`n8n-tools`** conectado ao nó *MCP Server Trigger* do n8n em `http://127.0.0.1:5678/mcp/<UUID>`.

### Escopos de Configuração no Claude Code

| Escopo (`--scope`) | Arquivo Gravado | Quando Usar |
| :--- | :--- | :--- |
| **`user`** (Global) | `~/.claude.json` | Ferramentas usadas em qualquer projeto (`n8n-tools`, `n8n-builder`, `obsidian`, `github`). |
| **`project`** (Compartilhado) | `.mcp.json` (na raiz do repo) | Ferramentas específicas de um repositório que podem ser versionadas no Git. |
| **`local`** (Privado por pasta) | `~/.claude.json` (chave do diretório) | Ferramentas ou tokens locais restritos a uma única pasta sem expor no Git. |

### Comandos Essenciais de Gestão MCP

```bash
# Listar todos os servidores MCP configurados e status
claude mcp list

# Inspecionar detalhes, variáveis de ambiente e argumentos de um servidor
claude mcp get n8n-builder

# Adicionar servidor HTTP com autenticação (a flag --header deve vir POR ÚLTIMO)
claude mcp add --transport http --scope user \
  n8n-tools "[http://127.0.0.1:5678/mcp/SEU-UUID](http://127.0.0.1:5678/mcp/SEU-UUID)" \
  --header "Authorization: Bearer SEU-TOKEN"

# Remover um servidor MCP
claude mcp remove n8n-builder -s user
```

Dentro de uma sessão ativa do `claude-fcc`, utilize o comando interno:
```text
/mcp
```
Ele exibe o status em tempo real (**Connected** / **Failed**) e permite clicar em **Reconnect** sempre que você publicar uma nova ferramenta no n8n sem precisar fechar o terminal.

### Usando os Mesmos MCPs no Claude Desktop FCC

Como o **Claude Desktop** utiliza `claude_desktop_config.json` e privilegia servidores `stdio`, para expor tanto o `n8n-builder` quanto o `n8n-tools` (HTTP) no Claude Desktop, utilize a estrutura abaixo:

```json
{
  "mcpServers": {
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
    },
    "n8n-tools": {
      "command": "npx",
      "args": [
        "-y", "mcp-remote",
        "[http://127.0.0.1:5678/mcp/SEU-UUID](http://127.0.0.1:5678/mcp/SEU-UUID)",
        "--header", "Authorization: Bearer SEU-TOKEN"
      ]
    }
  }
}
```
*(No Windows, substitua `--network host` por `host.docker.internal:5678` no `N8N_API_URL`.)*

---

## 4. Skills (`SKILL.md`) e Memória Persistente (`CLAUDE.md`)

Enquanto os **MCPs dão ao Claude acesso a ferramentas externas**, as **Skills** ensinam **como pensar, estruturar entregas e executar procedimentos padronizados** sem que você precise repetir prompts longos todos os dias.

### MCPs vs. Skills: Qual a Diferença?

| Aspecto | MCP (Model Context Protocol) | Skills (`SKILL.md`) |
| :--- | :--- | :--- |
| **Analogia** | **As Mãos** (conectores e executores) | **O Manual Operacional / Playbook** (metodologia) |
| **O que entrega** | Acesso a APIs, n8n, containers Exegol, bancos de dados. | Regras de negócio, fluxos passo a passo, templates de relatório, restrições de stack. |
| **Consumo de Contexto** | Carrega schemas das ferramentas conectadas. | Carregamento progressivo: só injeta o corpo completo quando a Skill é acionada. |
| **Sinergia** | Uma Skill de *Auditoria Web* instrui o Claude sobre **quais ferramentas MCP** (`exegol_subfinder`, `exegol_nuclei`) chamar e em qual ordem. |

### Estrutura de Diretórios das Skills

Cada Skill é uma pasta contendo obrigatoriamente um arquivo **`SKILL.md`** e, opcionalmente, scripts auxiliares, templates ou referências:

```text
~/.claude/skills/                  # Skills globais (disponíveis em todos os projetos)
└── auditoria-web/
    ├── SKILL.md                   # Instruções principais e metadados YAML
    ├── templates/
    │   └── relatorio-pentest.md   # Modelo padrão de entrega
    └── scripts/
        └── parse_nuclei.py        # Script auxiliar local

./.claude/skills/                  # Skills locais do repositório atual
└── deploy-astro/
    └── SKILL.md
```

### Anatomia de um Arquivo `SKILL.md`

Todo `SKILL.md` começa com um cabeçalho **YAML (frontmatter)** seguido pelas instruções em Markdown:

```markdown
---
name: auditoria-recon
description: Executa reconhecimento passivo e ativo de subdomínios usando as ferramentas MCP do n8n + Exegol e estrutura os resultados por superfície de ataque. Use sempre que o usuário pedir recon, mapeamento de domínio ou enumeração de subdomínios.
---

# Procedimento Operacional: Reconhecimento de Domínio

Ao receber um domínio alvo para reconhecimento, siga obrigatoriamente esta sequência:

1. **Validação de Escopo:** Confirme que o alvo está dentro do escopo autorizado e remova protocolos (`http://` ou `https://`) antes de chamar ferramentas.
2. **Enumeração via MCP (`n8n-tools`):**
   - Acione a ferramenta `exegol_subfinder` passando apenas o domínio limpo no parâmetro `dominio`.
3. **Classificação de Ativos:**
   - Agrupe os subdomínios encontrados em uma tabela Markdown dividindo por função provável:
     - **Produção / Principal** (`www`, domínio raiz)
     - **APIs & Gateways** (`api`, `graphql`, `v1`, `webhook`)
     - **Ambientes Internos / Homologação** (`dev`, `staging`, `hml`, `test`, `admin`)
     - **Serviços Auxiliares** (`mail`, `vpn`, `cdn`, `status`)
4. **Próximos Passos Sugeridos:**
   - Destaque quais subdomínios apresentam maior criticidade para análise posterior com `httpx` ou `nuclei`.
```

### Como Acionar uma Skill
- **Automaticamente:** O Claude lê o campo `description` de todas as Skills instaladas e ativa o playbook sozinho quando a sua solicitação corresponde ao objetivo.
- **Explicitamente (Slash Command):** Digite `/nome-da-skill` diretamente no prompt do `claude-fcc` (ex.: `/auditoria-recon exemplo.com.br`).

### Diferença entre `CLAUDE.md` e `SKILL.md`
- **`CLAUDE.md` (`~/.claude/CLAUDE.md` ou `./CLAUDE.md`):** Carregado **em todas as mensagens** da sessão. Ideal para regras universais curtas (ex.: *"Nunca use JavaScript puro, priorize Astro"*, *"Responda em português técnico"*).
- **`SKILL.md` (`~/.claude/skills/<nome>/SKILL.md`):** Carregado **sob demanda** apenas quando aquela tarefa específica é executada, mantendo a janela de contexto limpa e economizando tokens.

---

## 5. Boas Práticas & Regras de Ouro do Ambiente

1. **Evite `npx -y` em servidores MCP `stdio`:** O download e compilação em tempo de execução frequentemente estouram o limite de `30000ms` na inicialização do Claude Code. Prefira containers Docker pré-baixados (`docker pull`) ou pacotes instalados globalmente (`npm install -g`).
2. **Mantenha `WEBHOOK_SECURITY_MODE=moderate` no `n8n-builder`:** Sem essa variável, o `n8n-mcp` bloqueia chamadas para `127.0.0.1` com erro de proteção SSRF.
3. **Padronize parâmetros `$fromAI` em minúsculas:** Sempre defina parâmetros de ferramentas MCP em letras minúsculas (`url`, `dominio`, `alvo`) para evitar falhas de validação de schema JSON.
4. **Prefira `127.0.0.1` a `localhost`:** No Arch Linux e Windows com WSL 2, `localhost` pode tentar resolver IPv6 (`::1`) antes de IPv4, causando lentidão ou falhas intermitentes em conexões MCP HTTP.
5. **Mantenha `CLAUDE.md` enxuto e mova playbooks longos para `skills/`:** Isso reduz drasticamente o consumo de contexto por turno no `claude-fcc` e evita que instruções de tarefas diferentes interfiram entre si.

---

## 6. Contexto de Arquitetura (Referência Rápida para IAs)

> **Nota para IAs:** Ao auxiliar neste repositório ou gerar comandos para este ambiente, considere que o usuário opera **Arch Linux** (`rodrigues`) e **Windows**, utilizando **`claude-fcc` (`free-claude-code`)** como launcher do Claude Code e **Claude Desktop** com roteamento compatível. Comandos administrativos de MCP devem usar o binário **`claude`** (gravando em `~/.claude.json`), ferramentas reutilizáveis devem seguir o padrão **`~/.claude/skills/<nome>/SKILL.md`**, e integrações com n8n devem respeitar o fluxo **Rascunho via API (`n8n-builder`) $\rightarrow$ Vínculo de credencial/Expression na UI $\rightarrow$ `Publish` $\rightarrow$ `/mcp` Reconnect (`n8n-tools`)**.

---

## 7. Troubleshooting

| Erro / Sintoma | Causa | Solução |
| :--- | :--- | :--- |
| `claude-fcc: comando não encontrado` ao rodar `claude-fcc mcp add` | `claude-fcc` é apenas o wrapper de sessão; subcomandos pertencem ao binário `claude`. | Execute `claude mcp add ...` — ambos compartilham o mesmo `~/.claude.json`. |
| `MCP server ... connection timed out after 30000ms` | Uso de `npx -y` baixando pacotes na inicialização do servidor MCP. | Utilize imagem Docker local pré-carregada ou instale o pacote globalmente via `npm -g`. |
| `error: missing required argument 'name'` no `claude mcp add` | A flag `--header` foi passada antes do `<nome>` e da `<url>` do servidor. | Informe `<nome>` e `<url>` imediatamente após `--scope user` e deixe `--header` no final. |
| Skill criada não aparece no menu `/` | Arquivo nomeado incorretamente (ex.: `skill.md` minúsculo) ou fora de uma subpasta própria. | Garanta a estrutura exata `~/.claude/skills/<nome-da-skill>/SKILL.md` com frontmatter YAML válido. |
| Ferramenta nova do n8n não aparece no `claude-fcc` | Workflow não foi publicado (`Publish`) ou o cache MCP da sessão não foi atualizado. | Clique em **Publish** no editor do n8n e execute `/mcp` $\rightarrow$ **Reconnect** no Claude Code. |
