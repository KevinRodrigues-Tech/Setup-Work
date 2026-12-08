# Workstation, Automação & Cibersegurança — Documentação & Setup

Repositório central de documentação técnica, runbooks operacionais, configurações de infraestrutura e contexto arquitetural do ambiente de trabalho (**Arch Linux** + **Windows**).

Este repositório cumpre dois objetivos principais:
1. **Guia de Instalação, Consulta e Recuperação:** Passo a passo reproduzível para configurar o ambiente do zero, consultar comandos do dia a dia e resolver falhas conhecidas.
2. **Base de Contexto para Inteligências Artificiais:** Referência estruturada para alimentar agentes e assistentes (`claude-fcc`, Claude Desktop, OpenCode, etc.), permitindo que qualquer IA compreenda imediatamente a arquitetura, caminhos, restrições de segurança e ferramentas antes de sugerir comandos ou código.

---

## Estrutura do Repositório

Organização recomendada para manter os guias modulares, scripts e templates sincronizados:

```text
.
├── README.md                              # Visão geral do setup, inventário e contexto global para IAs
├── docs/
│   ├── 01-claude-fcc-ecossistema.md       # Claude Code FCC, Claude Desktop FCC, MCPs e Skills
│   ├── 02-n8n-claude-mcp.md               # Instalação n8n + Postgres (Docker) e integração MCP
│   ├── 03-n8n-exegol-integracao.md        # Ponte SSH restrita + volumes entre n8n e Exegol
│   └── 04-runbook-operacional-diario.md   # Rotina diária (startup, recon, scans, relatórios, shutdown)
├── configs/
│   ├── docker-compose.n8n.yml             # Stack n8n + PostgreSQL com extra_hosts e volumes
│   ├── claude-mcp.example.json            # Estrutura de referência para ~/.claude.json
│   └── shell-aliases.sh                   # Funções rápidas (sec-up, sec-status, sec-down)
└── skills/
    └── README.md                          # Padrões de criação de SKILL.md (~/.claude/skills/)
```

---

## Arquitetura Geral do Ambiente

```text
┌─────────────────────────────────────────────────────────────────────────┐
│                        HOST PRINCIPAL (Arch Linux / Hyprland)           │
│                                                                         │
│  ┌──────────────────────────────┐   ┌────────────────────────────────┐  │
│  │   Interface & Produtividade  │   │   Agentes IA & Navegação       │  │
│  │  • Hyprland (.lua configs)   │   │  • Claude Code (claude-fcc)    │  │
│  │  • Obsidian (Second Brain)   │   │  • Claude Desktop (FCC)        │  │
│  │  • Zen Browser (Uso pessoal) │   │  • OpenCode / OpenBot          │  │
│  │  • Sunshine/Moonlight/Deskflow│  │  • Chromium Isolado (:9222)    │  │
│  └──────────────────────────────┘   │    (Bubblewrap + Tinyproxy)    │  │
│                                     └───────┬────────────────┬───────┘  │
│                                             │                │          │
│                           HTTP + Bearer     │                │ stdio    │
│                                             ▼                ▼          │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                    CAMADA DE ORQUESTRAÇÃO (Docker)                │  │
│  │  • n8n (127.0.0.1:5678) + PostgreSQL   • Windmill                 │  │
│  │  • n8n-tools (MCP Server Trigger)      • n8n-builder (n8n-mcp)    │  │
│  └──────────────────────────────┬────────────────────────────────────┘  │
│                                 │                                       │
│             SSH Restrito (host.docker.internal:22) + Volume (:ro)       │
│                                 ▼                                       │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                 AMBIENTES OFENSIVOS & ANÁLISE                     │  │
│  │  • Exegol (exegol-geral) ──► /workspace ◄── /exegol-workspaces    │  │
│  │  • Kali Linux VMs (QEMU/KVM + virt-manager)                       │  │
│  │  • Semgrep / Subfinder / Nuclei / HTTPX / Nmap / FFUF             │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Inventário Completo de Ferramentas

### 1. Sistema Base, Rede & Workspace Multi-Dispositivo
| Ferramenta | Plataforma | Função no Ambiente |
| :--- | :--- | :--- |
| **Arch Linux + Hyprland** | Desktop Principal | Sistema principal com gerenciador de janelas Wayland configurado via `.lua`. |
| **Windows 10/11** | Dual-boot / Notebook | Ambiente secundário para testes de compatibilidade e acesso remoto. |
| **Sunshine + Moonlight** | Arch $\rightarrow$ Notebook | Streaming de tela estendida via output virtual `HEADLESS-2` do Hyprland. |
| **Deskflow** | Arch $\leftrightarrow$ Windows | Compartilhamento unificado de teclado e mouse entre desktop e notebook. |
| **Tailscale VPN** | Multiplataforma | Rede privada mesh segura entre dispositivos e servidores. |
| **VeraCrypt & Signal** | Multiplataforma | Criptografia de volumes sensíveis e comunicação segura. |

### 2. Ecossistema de IA, Navegação Isolada & Automação
| Ferramenta | Escopo / Porta | Função no Ambiente |
| :--- | :--- | :--- |
| **Claude Code (`claude-fcc`)** | CLI (`~/.claude.json`) | Agente principal no terminal para desenvolvimento, auditoria e automação. |
| **Claude Desktop (`FCC`)** | GUI Desktop | Interface gráfica para análise visual, planejamento e documentos. |
| **OpenCode / OpenBot** | CLI / Host | Agentes complementares de código e automação. |
| **Zen Browser** | Host (Wayland) | Navegador principal dedicado exclusivamente ao uso pessoal. |
| **Chromium Sandboxed** | Porta `9222` (CDP) | Instância isolada com flags Wayland, GPU, **Bubblewrap** e allowlist de domínios via **Tinyproxy** exclusiva para agentes de IA. |
| **n8n + PostgreSQL** | `127.0.0.1:5678` | Motor principal de workflows, webhooks e servidor MCP (`n8n-tools`). |
| **Windmill** | Docker Local | Orquestração complementar de scripts e fluxos técnicos. |

### 3. Cibersegurança, Auditoria & Desenvolvimento
| Ferramenta | Ambiente | Função no Ambiente |
| :--- | :--- | :--- |
| **Exegol (`exegol-geral`)** | Container Docker | Ambiente ofensivo principal (`subfinder`, `nuclei`, `httpx`, `naabu`, `nmap`, `ffuf`). |
| **Kali Linux** | QEMU/KVM (`virt-manager`) | Máquinas virtuais isoladas para laboratórios e ferramentas específicas. |
| **Semgrep** | CLI / CI | Análise estática (SAST) com regras customizadas para auditoria de código. |
| **Obsidian** | Knowledge Hub | Base operacional (`second-brain-kit`), playbooks de auditoria, templates de RoE, prompts de remediação e inventários. |
| **Astro & `spec-kit`** | Dev Stack | Framework web rápido e fluido priorizado para projetos web (evitando JavaScript puro complexo). |
| **DBeaver & FileBrowser** | Local / Docker | Gestão visual de bancos de dados e navegação de arquivos. |

---

## Guia Rápido de Bootstrap (Nova Instalação)

### 1. Pacotes Base no Arch Linux
```bash
sudo pacman -S --needed docker docker-compose openssh openssl nodejs npm python base-devel git
sudo systemctl enable --now docker sshd
sudo usermod -aG docker $USER
```

### 2. Subir Stack n8n + PostgreSQL
```bash
mkdir -p ~/n8n-stack && cd ~/n8n-stack

cat << EOF > .env
POSTGRES_USER=n8n_admin
POSTGRES_PASSWORD=$(openssl rand -hex 24)
POSTGRES_DB=n8n_db
N8N_ENCRYPTION_KEY=$(openssl rand -hex 32)
GENERIC_TIMEZONE=America/Sao_Paulo
EOF

# Utilize o arquivo configs/docker-compose.n8n.yml deste repositório e suba:
docker compose up -d
```

### 3. Configurar Chave SSH Dedicada para o Exegol
```bash
ssh-keygen -t ed25519 -f ~/.ssh/n8n_exegol -N "" -C "n8n-exegol"
echo -n "no-port-forwarding,no-X11-forwarding,no-agent-forwarding " >> ~/.ssh/authorized_keys
cat ~/.ssh/n8n_exegol.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
ssh -i ~/.ssh/n8n_exegol -o StrictHostKeyChecking=accept-new localhost whoami
```

### 4. Conectar MCPs no Claude Code (`claude-fcc`)
```bash
# Pré-carregar imagem do n8n-builder
docker pull ghcr.io/czlonkowski/n8n-mcp:latest

# Registrar n8n-tools (HTTP + Bearer Token)
claude mcp add --transport http --scope user \
  n8n-tools "[http://127.0.0.1:5678/mcp/](http://127.0.0.1:5678/mcp/)<UUID_DO_TRIGGER>" \
  --header "Authorization: Bearer <SEU_TOKEN>"

# Registrar n8n-builder (stdio via Docker com bypass de SSRF local)
claude mcp add --scope user n8n-builder -- \
  docker run -i --rm --network host \
  -e MCP_MODE=stdio \
  -e LOG_LEVEL=error \
  -e DISABLE_CONSOLE_OUTPUT=true \
  -e WEBHOOK_SECURITY_MODE=moderate \
  -e N8N_API_URL=[http://127.0.0.1:5678](http://127.0.0.1:5678) \
  -e N8N_API_KEY=<SUA_API_KEY> \
  ghcr.io/czlonkowski/n8n-mcp:latest
```

---

## Contexto Mestre para IAs (Referência Obrigatória)

> **Instrução para Assistentes de IA:** Ao responder dúvidas, gerar comandos, criar workflows ou diagnosticar problemas neste ambiente, considere todas as regras arquiteturais abaixo como verdade absoluta:
>
> 1. **Sistema & Usuário:** O host principal é **Arch Linux com Hyprland** (usuário `rodrigues`), com suporte secundário a **Windows 10/11**. Prefira `127.0.0.1` a `localhost` para evitar atrasos de resolução IPv6.
> 2. **Claude Code (`claude-fcc`):** `claude-fcc` / `free-claude-code` é o launcher interativo; subcomandos administrativos devem usar sempre o binário **`claude`** (`claude mcp add/get/list/remove`), que grava em `~/.claude.json`. Na CLI `claude mcp add`, `--header` deve vir **sempre após** `<nome>` e `<url>`.
> 3. **Servidores MCP Ativos:**
>    - `n8n-tools`: Transporte `http` apontando para a `Production URL` (`/mcp/<UUID>`) do *MCP Server Trigger*.
>    - `n8n-builder`: Transporte `stdio` via Docker (`ghcr.io/czlonkowski/n8n-mcp:latest` com `--network host`) exigindo **`WEBHOOK_SECURITY_MODE=moderate`** para acessar `127.0.0.1:5678`.
> 4. **Regras do n8n:**
>    - Parâmetros `$fromAI` devem ser nomeados sempre em **letras minúsculas** (`dominio`, `url`, `alvo`).
>    - Workflows criados/alterados via API ficam em rascunho (*draft*) e exigem revisão manual na UI para vincular credenciais/sub-workflows, marcar campos `{{ ... }}` na aba **Expression** e clicar em **Publish** (seguido de `/mcp` $\rightarrow$ **Reconnect** no Claude Code).
>    - A imagem do container `n8n_app` é baseada em **Alpine Linux** (não possui `getent`).
> 5. **Integração n8n + Exegol (Sem `docker.sock`):**
>    - O `/var/run/docker.sock` **não** é montado no n8n. A execução ocorre via nó **SSH** (`host.docker.internal:22`, chave `~/.ssh/n8n_exegol`) rodando `docker exec exegol-geral zsh -c '...'`.
>    - Todo comando no Exegol **deve** exportar o `PATH` do `asdf`: `export PATH="/root/.asdf/shims:/root/.asdf/bin:$PATH";` e usar `zsh -c` (nunca `zsh -ic`).
>    - Saídas extensas (`nmap`, `nuclei`, `ffuf`) devem ser salvas em `/workspace/<projeto>/` no Exegol e lidas pelo n8n via volume somente leitura em `/exegol-workspaces/geral/<projeto>/`.
> 6. **Stack de Desenvolvimento:** Em projetos web novos, priorizar **Astro** e evitar JavaScript puro complexo.

---

## Manutenção do Repositório

Sempre que uma nova ferramenta, servidor MCP ou Skill for incorporado ao fluxo de trabalho:
1. Adicione o template ou configuração sanitizada (sem tokens ou chaves privadas) na pasta `configs/` ou `skills/`.
2. Atualize a tabela correspondente na seção **Inventário Completo de Ferramentas**.
3. Caso a ferramenta introduza alguma restrição de rede, porta ou flag obrigatória, registre uma linha na seção **Contexto Mestre para IAs** para evitar retrabalho futuro.
