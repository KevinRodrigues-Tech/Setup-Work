# OpenBot — Guia de Instalação, Integração (FCC, OpenCode, MCPs & Skills) e Hardening

## 1. Visão Geral

O **OpenBot** (`openbot.run`) é um orquestrador desktop *local-first* voltado para coordenação de múltiplos agentes de IA em paralelo. Ele integra CLIs de agentes (como **Claude Code** e **OpenCode**), navegador embutido controlável, filas persistentes (FIFO), rotinas agendadas, memória persistente e suporte a **Skills** e **servidores MCP**.

### Papel na Stack (Desenvolvimento & Cibersegurança)

* **Onde se destaca:** Automação de pesquisa técnica, triagem passiva de OSINT, orquestração de múltiplos agentes especializados (ex.: um agente revisando código, outro estruturando relatórios) e fluxos locais de produtividade.
* **Arquitetura recomendada de provedores:**
  * **Provedor `Claude` (via Claude Code CLI + Free Claude Code):** Rota principal para modelos roteados pelo FCC (`Fable 5.2`, `Opus 5.5`, `Sonnet 5.5`, `Haiku 5.5`), preservando níveis de *reasoning*, *fallbacks* automáticos e todos os servidores MCP globais sem exigir assinatura paga da Anthropic.
  * **Provedor `OpenCode` (via OpenCode CLI):** Rota secundária para modelos diretos via chaves próprias (`google/...`, `nvidia/...`) e modelos gratuitos nativos (`opencode/...-free`).

> **Por que não encadear `OpenCode -> FCC` dentro do OpenBot?**
> O OpenBot se comunica com o OpenCode via protocolo ACP e injeta instruções de contexto como blocos `system` no meio do array `messages[]`. O roteador do FCC segue estritamente a especificação `/v1/messages` da Anthropic (que exige `system` apenas no nível raiz da requisição) e bloqueia o payload com o erro `System messages belong in the top-level 'system' field, not in 'messages'`. Usar o provedor nativo **Claude** no OpenBot evita esse conflito.

### Premissas de Segurança e Licenciamento

* **Execução irrestrita (`danger-full-access`):** Os agentes operam sem confirmação por comando (`approvalPolicy: never`), podendo ler/alterar arquivos, executar comandos no shell e controlar o navegador. Em cenários de cibersegurança ou OSINT envolvendo repositórios de terceiros e páginas externas, execute o OpenBot **dentro de uma VM dedicada (QEMU/KVM) ou container isolado**, evitando *prompt injection* indireto no host principal.
* **Perfil de navegador:** Utilize um perfil limpo no navegador embutido, sem sessões pessoais ou corporativas autenticadas.
* **Licenciamento:** Distribuído sob *PolyForm Noncommercial 1.0.0* — gratuito para uso pessoal, estudo e pesquisa; entregas comerciais exigem licença comercial ou uso direto das CLIs.

---

## 2. Configuração no Windows

### 2.1 Pré-requisitos

Abra o **PowerShell** e instale o executor Python `uv` (necessário para servidores MCP baseados em `uvx`) e as CLIs globais:

```powershell
# Instalar uv / uvx
winget install --id=astral-sh.uv -e

# Instalar Claude Code CLI e Free Claude Code (FCC)
npm install -g @anthropic-ai/claude-code free-claude-code

# Instalar OpenCode CLI (opcional, para rotas diretas Google/NVIDIA)
winget install --id=Anomaly.OpenCode -e
```

### 2.2 Integrar Claude Code CLI ao Free Claude Code (FCC)

1. Inicie o **Free Claude Code (`free-claude-code`)**, configure suas contas no painel web (`http://127.0.0.1:8082/admin`) e clique em **Apply** para gerar `%USERPROFILE%\.fcc\.env`.
2. Grave o arquivo `%USERPROFILE%\.claude\settings.json` em **UTF-8 sem BOM** apontando o CLI global para o servidor local do FCC:

```powershell
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.claude" | Out-Null

$token = (Select-String -Path "$env:USERPROFILE\.fcc\.env" -Pattern "^ANTHROPIC_AUTH_TOKEN=(.+)$").Matches.Groups[1].Value.Trim('"')
if (-not $token) { $token = "fcc-local" }

$json = (@{
  env = @{
    ANTHROPIC_BASE_URL   = "[http://127.0.0.1:8082](http://127.0.0.1:8082)"
    ANTHROPIC_AUTH_TOKEN = $token
  }
} | ConvertTo-Json -Depth 3)

[System.IO.File]::WriteAllText(
  "$env:USERPROFILE\.claude\settings.json",
  $json,
  [System.Text.UTF8Encoding]::new($false)
)
```

> **Nota sobre `.claude.json` no Windows:** Evite manipular `%USERPROFILE%\.claude.json` usando `ConvertFrom-Json` no PowerShell 5.1, pois o cmdlet não diferencia maiúsculas/minúsculas em caminhos de projetos históricos (`c:/...` vs `C:/...`). Edite o arquivo diretamente pelo VS Code se necessário.

3. Valide a comunicação do CLI com o FCC (com o servidor do FCC aberto em segundo plano):

```powershell
claude -p "responda apenas ok"
```

### 2.3 Configurar OpenCode CLI (Rotas Diretas)

1. Autentique suas chaves diretamente no cofre do OpenCode (copiando apenas o valor limpo das chaves em `.fcc\.env`, sem colchetes `["` ou `"]`):

```powershell
opencode auth login
# Selecione Google -> cole sua GEMINI_API_KEY
# Rode novamente e selecione NVIDIA -> cole sua NVIDIA_NIM_API_KEY (nvapi-...)
```

2. Crie `%USERPROFILE%\.config\opencode\opencode.json` bloqueando o provedor `anthropic` direto e definindo modelos padrão para evitar cobranças *pay-as-you-go* em rotas `opencode/`:

```json
{
  "$schema": "[https://opencode.ai/config.json](https://opencode.ai/config.json)",
  "model": "google/gemini-2.5-pro",
  "small_model": "google/gemini-2.5-flash",
  "disabled_providers": ["anthropic"]
}
```

### 2.4 Ativar no OpenBot (Windows)

1. Instale e abra o **OpenBot** (`openbot.run`). Caso já estivesse aberto antes da configuração, encerre-o completamente pela bandeja do sistema e reabra.
2. Acesse **Configurações (`Local`) → Provedores**.
3. Na seção *Other providers*, clique em **Claude** para ativá-lo via FCC local (sem necessidade de login pago) e defina **Claude** como **Provedor padrão** no topo da página.

---

## 3. Configuração no Linux (Arch Linux)

### 3.1 Pré-requisitos e Ambiente `npm` sem `sudo`

Instale os pacotes base pelos repositórios oficiais e configure o prefixo global do `npm` em `~/.local`:

```bash
sudo pacman -S --needed nodejs npm uv git curl jq xdg-utils chromium

mkdir -p ~/.local/bin
npm config set prefix "$HOME/.local"
```

Garanta que `~/.local/bin` esteja no `PATH` do seu shell (`~/.bashrc` ou `~/.zshrc`):

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 3.2 Free Claude Code (FCC) como Serviço em Segundo Plano

1. Instale o FCC e crie um link simbólico em `/usr/local/bin` (aplicações gráficas no Arch Linux não carregam o `PATH` customizado do `.bashrc`/`.zshrc`):

```bash
npm install -g free-claude-code
sudo ln -sf "$HOME/.local/bin/free-claude-code" /usr/local/bin/free-claude-code
```

2. Execute `free-claude-code` uma vez para configurar os provedores e *Model Config* em `http://127.0.0.1:8082/admin` (clicando em **Apply**), depois encerre com `Ctrl + C`.
3. Configure o serviço via `systemd --user` para iniciar automaticamente com a sessão:

```bash
mkdir -p ~/.config/systemd/user

cat << 'EOF' > ~/.config/systemd/user/fcc.service
[Unit]
Description=Free Claude Code Local Server
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/free-claude-code
Restart=on-failure
RestartSec=3

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now fcc.service
systemctl --user status fcc.service
```

### 3.3 Integrar Claude Code CLI Global ao FCC

1. Instale o CLI e exponha os binários em `/usr/local/bin` para que a interface gráfica do OpenBot os localize em ambiente limpo:

```bash
npm install -g @anthropic-ai/claude-code

sudo ln -sf "$(which claude)" /usr/local/bin/claude
sudo ln -sf "$(which node)" /usr/local/bin/node
sudo ln -sf "$(which npx)" /usr/local/bin/npx
```

2. Grave `~/.claude/settings.json` e marque o *onboarding* como concluído em `~/.claude.json` (evitando prompt de login pago da Anthropic):

```bash
mkdir -p ~/.claude
TOKEN=$(grep -E '^ANTHROPIC_AUTH_TOKEN=' ~/.fcc/.env 2>/dev/null | cut -d'=' -f2- | tr -d '"')
TOKEN=${TOKEN:-fcc-local}

cat << EOF > ~/.claude/settings.json
{
  "env": {
    "ANTHROPIC_BASE_URL": "[http://127.0.0.1:8082](http://127.0.0.1:8082)",
    "ANTHROPIC_AUTH_TOKEN": "$TOKEN"
  }
}
EOF

[ -s ~/.claude.json ] || echo '{}' > ~/.claude.json
jq '.hasCompletedOnboarding = true' ~/.claude.json > ~/.claude.json.tmp && mv ~/.claude.json.tmp ~/.claude.json
```

3. Valide no mesmo ambiente restrito utilizado pelo OpenBot:

```bash
env -i HOME="$HOME" PATH="/usr/local/bin:/usr/bin:/bin" /usr/local/bin/claude -p "responda apenas ok"
```

### 3.4 Configurar OpenCode CLI no Arch Linux (Opcional)

```bash
yay -S opencode-bin
# Caso utilize o instalador oficial em ~/.opencode/bin:
# sudo ln -sf "$HOME/.opencode/bin/opencode" /usr/local/bin/opencode

opencode auth login
```

Crie `~/.config/opencode/opencode.json`:

```bash
mkdir -p ~/.config/opencode

cat << 'EOF' > ~/.config/opencode/opencode.json
{
  "$schema": "[https://opencode.ai/config.json](https://opencode.ai/config.json)",
  "model": "google/gemini-2.5-pro",
  "small_model": "google/gemini-2.5-flash",
  "disabled_providers": ["anthropic"]
}
EOF
```

### 3.5 Instalação e Execução do OpenBot no Arch Linux

1. Baixe o `.AppImage` Linux em `openbot.run`, mova para `~/.local/bin/openbot` e dê permissão de execução:

```bash
mv ~/Downloads/*[oO]pen[bB]ot*.AppImage ~/.local/bin/openbot
chmod +x ~/.local/bin/openbot
```

2. Inicie o aplicativo contornando a restrição de *user namespace sandbox* do Electron no Arch:

```bash
openbot --no-sandbox
```

*(Nota: em sessões Wayland, toda a orquestração local, navegador embutido e MCPs funcionam normalmente; apenas o recurso nativo de Área de Trabalho Remota do OpenBot exige sessão X11.)*

3. **(Opcional) Criar lançador `.desktop` no menu do sistema:**

```bash
mkdir -p ~/.local/share/applications

cat << EOF > ~/.local/share/applications/openbot.desktop
[Desktop Entry]
Name=OpenBot
Comment=Orquestrador Local Multi-Agente
Exec=$HOME/.local/bin/openbot --no-sandbox
Terminal=false
Type=Application
Categories=Development;Utility;
EOF
```

---

## 4. Integração de Servidores MCP (Cibersegurança, SAST e OSINT)

O OpenBot herda automaticamente os servidores MCP registrados no **escopo global (`--scope user`)** do Claude Code (`~/.claude.json` na chave raiz `.mcpServers`) sempre que o agente utiliza o provedor **Claude**.

### 4.1 Migrar MCPs Existentes no Linux

Como o comando `claude mcp add-from-claude-desktop` é restrito a macOS/WSL, promova servidores já configurados em projetos locais ou no Claude Desktop para a raiz global usando `jq`:

```bash
cp ~/.claude.json ~/.claude.json.bak

jq '
  .mcpServers = (
    (.mcpServers // {}) +
    ([.projects[]?.mcpServers // {}] | add // {})
  )
' ~/.claude.json.bak > ~/.claude.json

if [ -f ~/.config/Claude/claude_desktop_config.json ]; then
  jq -s '.[0] * {mcpServers: ((.[0].mcpServers // {}) + (.[1].mcpServers // {}))}' \
    ~/.claude.json ~/.config/Claude/claude_desktop_config.json > ~/.claude.json.tmp \
    && mv ~/.claude.json.tmp ~/.claude.json
fi
```

### 4.2 Catálogo de MCPs Recomendados

> **Diferença de sintaxe entre sistemas:** No **Windows**, comandos baseados em `npx` exigem o prefixo `cmd /c` (`-- cmd /c npx -y ...`). No **Linux**, execute `npx` e `uvx` diretamente.

| Servidor MCP | Finalidade | Autenticação |
| :--- | :--- | :--- |
| **`semgrep-mcp`** | Análise estática de segurança (SAST) e detecção de vulnerabilidades no código | Opcional (`SEMGREP_APP_TOKEN`) |
| **`mcp-server-git`** | Auditoria de commits, *diffs* e histórico de repositórios Git | Não exige |
| **`@burtthecoder/mcp-shodan`** | Reconhecimento de rede, banners, TLS, DNS e CVEDB (CVSS/EPSS/KEV) | `SHODAN_API_KEY` |
| **`@burtthecoder/mcp-virustotal`** | Threat Intelligence e triagem de IoCs (hashes, URLs, domínios, IPs) | `VIRUSTOTAL_API_KEY` |
| **`osint-mcp`** | OSINT passivo (WHOIS, transparência de certificados, subdomínios) | Opcional |
| **`@playwright/mcp`** | Inspeção web, requisições de rede, console e automação de navegador | Não exige |
| **`mcp-server-fetch`** | Coleta HTTP direta com conversão de HTML para Markdown | Não exige |
| **`@modelcontextprotocol/server-filesystem`** | Leitura/escrita controlada em diretórios específicos | Não exige |

#### Comandos de Instalação — Linux (Arch)

```bash
# SAST & Git
claude mcp add --scope user semgrep -- uvx semgrep-mcp
claude mcp add --scope user git -- uvx mcp-server-git

# OSINT & Threat Intelligence
claude mcp add --scope user -e SHODAN_API_KEY="SUA_CHAVE_SHODAN" shodan -- npx -y @burtthecoder/mcp-shodan
claude mcp add --scope user -e VIRUSTOTAL_API_KEY="SUA_CHAVE_VT" virustotal -- npx -y @burtthecoder/mcp-virustotal
claude mcp add --scope user osint -- uvx osint-mcp

# Web, Coleta HTTP & Arquivos (usando Chromium nativo do Arch)
claude mcp add --scope user playwright -- npx -y @playwright/mcp@latest --executable-path /usr/bin/chromium
claude mcp add --scope user fetch -- uvx mcp-server-fetch
claude mcp add --scope user filesystem -- npx -y @modelcontextprotocol/server-filesystem "$HOME/Documentos"
```

#### Comandos de Instalação — Windows (PowerShell)

```powershell
# SAST & Git
claude mcp add --scope user semgrep -- uvx semgrep-mcp
claude mcp add --scope user git -- uvx mcp-server-git

# OSINT & Threat Intelligence
claude mcp add --scope user -e SHODAN_API_KEY="SUA_CHAVE_SHODAN" shodan -- cmd /c npx -y @burtthecoder/mcp-shodan
claude mcp add --scope user -e VIRUSTOTAL_API_KEY="SUA_CHAVE_VT" virustotal -- cmd /c npx -y @burtthecoder/mcp-virustotal
claude mcp add --scope user osint -- uvx osint-mcp

# Web, Coleta HTTP & Arquivos
claude mcp add --scope user playwright -- cmd /c npx -y @playwright/mcp@latest
claude mcp add --scope user -e PYTHONIOENCODING="utf-8" fetch -- uvx mcp-server-fetch
claude mcp add --scope user filesystem -- cmd /c npx -y @modelcontextprotocol/server-filesystem "$env:USERPROFILE\Documents"
```

### 4.3 Validação dos MCPs

1. Confirme que todos os servidores conectam no ambiente isolado do OpenBot:

```bash
env -i HOME="$HOME" PATH="/usr/local/bin:/usr/bin:/bin" /usr/local/bin/claude mcp list
```

2. Reinicie o OpenBot (`pkill -f openbot && openbot --no-sandbox`), abra um chat com o provedor **Claude** (`Fable 5.2`) selecionado no topo e force uma chamada de ferramenta:

> *"Use a ferramenta MCP fetch para acessar https://example.com e me retornar o título da página."*

---

## 5. Skills no OpenBot (`SKILL.md`)

Diferente dos servidores MCP (que expõem ferramentas externas em execução), as **Skills** no OpenBot são pacotes locais de instruções e fluxos armazenados em `.openbot/skills/<nome-da-skill>/SKILL.md` dentro do workspace.

* **Adicionar via repositório GitHub:** Peça diretamente no chat do agente para clonar o repositório desejado, copiar a pasta contendo o `SKILL.md` para `.openbot/skills/<nome>` e registrá-la via ferramentas nativas `openbot.create_skill` e `openbot.set_skill_enabled`.
* **Gerenciar pela interface:** Em **Configurações do Agente → Sabe → Habilidades**, visualize e ative/desative skills atribuídas ao agente.
* **Invocação:** Digite `/<nome-da-skill>` no campo de mensagem ou mencione a skill diretamente no prompt.

---

## 6. Troubleshooting Rápido

| Sintoma / Erro | Causa | Resolução |
| :--- | :--- | :--- |
| `Insufficient balance` (`opencode/claude-opus-...`) | Modelo pago do gateway nativo da OpenCode selecionado | Trocar o provedor do agente para **Claude** (FCC) ou selecionar modelos `google/...`, `nvidia/...` ou `...-free`. |
| `System messages belong in the top-level 'system' field` | Uso do roteador FCC através do provedor `OpenCode` | Usar o provedor nativo **Claude** conectado ao FCC via `~/.claude/settings.json`. |
| `O provedor do modelo "anthropic" recusou a solicitação` | Chave inválida salva em `anthropic` no cofre do OpenCode | Rodar `opencode auth logout` → remover **Anthropic** e manter `"disabled_providers": ["anthropic"]` no `opencode.json`. |
| OpenBot não abre no Arch Linux (`SUID sandbox`) | Restrição de *user namespaces* do Electron | Iniciar sempre com `openbot --no-sandbox`. |
| OpenBot lista apenas os 2 MCPs internos | Agente usando `OpenCode` ou MCPs salvos apenas em escopo local de projeto | Selecionar provedor **Claude** no topo do chat, promover MCPs para `.mcpServers` na raiz de `~/.claude.json` e reiniciar o OpenBot. |
