# 🎨 OpenDesign + Free Claude Code (`claude-fcc`) — Setup Multiplataforma

Documentação completa de instalação, integração e configuração da stack de **Design Systems e Engenharia de UI** utilizando o **OpenDesign** conectado ao proxy local **Free Claude Code (`claude-fcc`)** no **Windows** e no **Arch Linux**.

---

## 📐 Arquitetura da Stack

O **`claude-fcc`** atua como um gateway local (porta padrão `8082`) que traduz chamadas no formato nativo da API da Anthropic (`/v1/messages`) e OpenAI (`/v1/chat/completions`) para os provedores configurados no painel (Gemini, OpenAI/ChatGPT e NVIDIA NIM). O **OpenDesign** conecta-se a esse proxy via **Claude Code CLI** ou diretamente via **API**, compartilhando servidores MCP e Skills.

```mermaid
flowchart LR
    OD[OpenDesign Desktop] -->|Modo CLI Local| CLI[Claude Code CLI]
    OD -->|Modo Provedor API| FCC[claude-fcc Proxy<br/>localhost:8082]
    CLI -->|ANTHROPIC_BASE_URL| FCC
    CLI <-->|stdio / HTTP| MCP[Servidores MCP]
    CLI <-->|Auto-contexto| SK[Skills Locais + Nativas]
    FCC --> P1[Google Gemini]
    FCC --> P2[OpenAI / ChatGPT]
    FCC --> P3[NVIDIA NIM]
```

---

## 📋 Pré-requisitos Gerais

* **Free Claude Code (`claude-fcc`)** instalado, configurado com seus provedores e rodando localmente em `http://localhost:8082`.
* **Node.js `v24.x`** (obrigatório para compatibilidade nativa com o monorepo do OpenDesign).
* **pnpm `v10.x`** e **Git**.
* **Python 3** com `pip` (para servidores MCP locais baseados em Python).

---

## 🪟 Instalação e Configuração no Windows

### 1. Configurar Variáveis de Ambiente Globais

Para que a interface gráfica do OpenDesign reconheça o **Claude Code CLI** sem solicitar login oficial na Anthropic (herdando automaticamente suas **Skills**, **Plugins** e **MCPs**):

1. Pressione `Win`, pesquise por **Editar as variáveis de ambiente do sistema** e clique em **Variáveis de Ambiente**.
2. Em **Variáveis de usuário**, adicione:
   * `ANTHROPIC_BASE_URL` = `http://localhost:8082`
   * `ANTHROPIC_API_KEY` = `sk-ant-fcc-local` *(ou a chave definida no seu arquivo `%USERPROFILE%\.fcc\.env`)*
3. Abra um novo PowerShell e valide:
   ```powershell
   echo $env:ANTHROPIC_BASE_URL
   ```

### 2. Conectar o `claude-fcc` no OpenDesign

Abra o OpenDesign, acesse **Configurações / Modelos e provedores** e escolha um dos modos abaixo:

* **Modo 1 — CLI Local (Recomendado para herdar Skills e MCPs):**
  1. Vá na aba **CLI local**.
  2. Clique em **Reeescanear** e depois em **Testar** no cartão do **Claude Code**.
  3. Com as variáveis globais ativas, o status será validado automaticamente pelo proxy.

* **Modo 2 — Provedores de API (Conexão direta sem wrapper CLI):**
  1. Vá na aba **Provedores de API → Anthropic**.
  2. **Predefinição do provedor:** `Anthropic (Claude)`
  3. **Chave de API:** `sk-ant-fcc-local`
  4. **URL base:** `http://localhost:8082` *(sem `/v1` no final; caso utilize o modo **Provedor personalizado / OpenAI Compatible**, utilize `http://localhost:8082/v1`)*
  5. **Modelo:** `claude-sonnet-4-5` *(o `claude-fcc` fará o roteamento conforme o seu **Model Config**)*

> **Nota:** Deixe a aba **Provedores de mídia** limpa caso não utilize chaves externas de geração de imagem/áudio (como AIHubMix ou Fal.ai).

### 3. Preparar os MCPs Python no Windows

Os servidores baseados em `npx` são baixados automaticamente, mas os servidores locais em Python precisam das dependências instaladas no ambiente do Windows:

```powershell
# Instalar o otimizador de contexto Headroom
pip install "headroom-ai[mcp]"

# Criar diretório para scripts locais e instalar dependências do desktop-control
mkdir "$env:USERPROFILE\mcp-scripts" -Force
pip install mcp pyautogui pillow
```

*(Copie o script `desktop_control_mcp.py` para `%USERPROFILE%\mcp-scripts\desktop_control_mcp.py`.)*

---

## 🐧 Instalação e Configuração no Arch Linux

No Arch Linux, o OpenDesign é compilado diretamente a partir do repositório oficial (`nexu-io/open-design`). Como o repositório é um monorepo que exige **Node.js `~24`**, é necessário isolar a versão do Node e do `pnpm` para evitar conflitos de ABI e falhas de segmentação com o Node 26 padrão dos repositórios do Arch.

### 1. Instalar Dependências Base

```bash
sudo pacman -S --needed git nodejs npm pnpm base-devel fnm
```

### 2. Clonar o Repositório e Isolar o Node 24 + `pnpm@10`

```bash
git clone [https://github.com/nexu-io/open-design.git](https://github.com/nexu-io/open-design.git) ~/open-design
cd ~/open-design

# Instalar e ativar o Node 24 via fnm
fnm install 24
eval "$(fnm env --use-on-cd)"
fnm use 24

# Instalar o pnpm v10 isolado dentro do Node 24 (evita conflito com /usr/bin/pnpm)
npm install -g pnpm@10
hash -r
```

*(Opcional: adicione `eval "$(fnm env --use-on-cd)"` ao final do seu `~/.bashrc` ou `~/.zshrc`.)*

### 3. Instalar Pacotes, Módulos Nativos e Binário do Electron

Execute a instalação aprovando os scripts de build nativos (`node-pty`, `electron`, `@ffmpeg-installer`, `@ffprobe-installer`) e recompilando o `better-sqlite3` contra a `glibc` do sistema:

```bash
pnpm install
pnpm approve-builds
# No menu interativo: pressione 'a' para selecionar todos, Enter e 'y' para confirmar

# Forçar compilação nativa do SQLite e do pseudo-terminal (necessário para o CLI local)
npm_config_build_from_source=true pnpm rebuild better-sqlite3 node-pty
```

**Correção caso o binário do Electron não seja baixado automaticamente:**

```bash
find . -name "electron" -type d -path "*node_modules*" -exec rm -rf {} +
pnpm install
node $(find node_modules/.pnpm -path "*/node_modules/electron/install.js" | head -n 1)
```

### 4. Configurar Variáveis de Ambiente para Sessão Gráfica (Wayland / X11)

Aplicativos iniciados por lançadores gráficos no Arch Linux não leem o `~/.bashrc`. Registre as variáveis do `claude-fcc` no `environment.d` do systemd do usuário:

```bash
mkdir -p ~/.config/environment.d
cat << 'EOF' > ~/.config/environment.d/claude-fcc.conf
ANTHROPIC_BASE_URL=http://localhost:8082
ANTHROPIC_API_KEY=sk-ant-fcc-local
EOF
```

### 5. Criar Script Inicializador e Atalho `.desktop`

Como o monorepo utiliza o script `tools-dev` para iniciar a aplicação, crie um wrapper executável e registre o atalho no lançador de aplicativos do sistema:

```bash
# 1. Criar script launcher com Node 24 e variáveis do claude-fcc
mkdir -p ~/.local/bin
cat << 'EOF' > ~/.local/bin/open-design-launcher
#!/usr/bin/env bash
export PATH="$HOME/.local/bin:$PATH"
eval "$(fnm env)"
fnm use 24 >/dev/null 2>&1

export ANTHROPIC_BASE_URL="http://localhost:8082"
export ANTHROPIC_API_KEY="sk-ant-fcc-local"

cd "$HOME/open-design" || exit 1
exec pnpm tools-dev > /tmp/open-design.log 2>&1
EOF
chmod +x ~/.local/bin/open-design-launcher

# 2. Registrar entrada no menu de aplicativos
mkdir -p ~/.local/share/applications
cat << 'EOF' > ~/.local/share/applications/open-design.desktop
[Desktop Entry]
Type=Application
Name=OpenDesign
Comment=Design System Studio conectado ao claude-fcc
Exec=/home/rodrigues/.local/bin/open-design-launcher
Icon=applications-graphics
Terminal=false
Categories=Development;Graphics;
StartupNotify=true
EOF
update-desktop-database ~/.local/share/applications/ 2>/dev/null || true
```

*(Caso o aplicativo demore a abrir na primeira execução, acompanhe os logs em tempo real com `tail -f /tmp/open-design.log`.)*

---

## 🧠 Como Funcionam MCPs vs. Skills no OpenDesign

| Recurso | Como é ativado | Como é invocado no chat | Papel no ambiente |
| :--- | :--- | :--- | :--- |
| **Servidores MCP** | `Integrações → MCP` (caixinha marcada) | Comando `/mcp <nome-do-servidor>` ou automaticamente pelo agente | Fornece ferramentas externas (ler arquivos, validar WCAG, inspecionar navegador, gerar SVGs, publicar HTML). |
| **Skills** | `Integrações → Skills` (chave verde ativada) | **Automático** pelo contexto do prompt (não aparece no menu `/`) | Unifica as skills nativas do OpenDesign com `~/.claude/skills`, definindo padrões de código, estética e regras de arquitetura. |

---

## 🔌 Stack de Servidores MCP Configurados

### 1. Core de Engenharia, Contexto e Sistema

| Servidor | Transporte | Função Principal | Status Padrão |
| :--- | :--- | :--- | :--- |
| **`filesystem`** | `stdio` | Leitura e escrita controlada de tokens, CSS e componentes no diretório de projetos. | ✅ Ativo |
| **`github`** | `stdio` | Criação de repositórios, branches, issues e commits diretamente pelo agente. | ✅ Ativo |
| **`context7`** | `stdio` | Consulta documentação atualizada de frameworks (Astro, Tailwind, Shadcn, React). | ✅ Ativo |
| **`playwright`** | `stdio` | Abre o projeto em navegador real para inspeção visual, responsividade e testes E2E. | ✅ Ativo |
| **`headroom`** | `stdio` | Compressão e otimização inteligente de contexto para reduzir consumo de tokens. | ✅ Ativo |
| **`fetch`** | `stdio` | Busca URLs externas e converte páginas HTML em Markdown limpo para referência. | ✅ Ativo |
| **`desktop-control`** | `stdio` | Automação de interface gráfica local via Python (`desktop_control_mcp.py`). | ⏸️ Sob demanda |

### 2. Design Systems, Componentes e Acessibilidade

| Servidor | Transporte | Função Principal | Status Padrão |
| :--- | :--- | :--- | :--- |
| **`shadcn/ui`** | `stdio` | Acesso direto ao código-fonte e metadados reais dos componentes sem alucinação de props. | ✅ Ativo |
| **`21st.dev Magic`** | `stdio` | Geração de componentes e blocos visuais refinados em React/TSX. | ✅ Ativo |
| **`FlyonUI`** | `stdio` | Blocos completos em TailwindCSS (heroes, grids, tabelas de preços) sem exigir chave de API. | ✅ Ativo |
| **`Design Token Bridge`** | `stdio` | Conversão de tokens entre Tailwind, CSS Variables, Figma e W3C DTCG + validação de contraste. | ✅ Ativo |
| **`Design System Extractor`** | `stdio` | Extração de variantes, estilos computados e tokens a partir de instâncias Storybook. | ✅ Ativo |
| **`A11y (WCAG)`** | `stdio` | Auditoria automatizada de acessibilidade (WCAG 2.0/2.1/2.2 A, AA, AAA) e atributos ARIA. | ✅ Ativo |

### 3. Assets, Diagramas e Publicação

| Servidor | Transporte | Função Principal | Status Padrão |
| :--- | :--- | :--- | :--- |
| **`Prompt-to-Asset`** | `stdio` | Geração de pacotes completos de favicons, imagens Open Graph, logos e ícones vetoriais. | ✅ Ativo |
| **`Allyson (animated SVG)`** | `stdio` | Converte SVGs estáticos em componentes animados prontos para uso no código. | ✅ Ativo |
| **`Imagician`** | `stdio` | Pós-processamento local de imagens (redimensionamento, crop e conversão para WebP/AVIF). | ✅ Ativo |
| **`Mermaid diagrams`** | `stdio` | Renderiza diagramas de arquitetura, sequência e estado em SVG/PNG para documentação. | ✅ Ativo |
| **`PageDrop`** | `stdio` | Deploy instantâneo de HTML, Markdown, PDF ou `.zip` em URL pública sem exigir conta. | ✅ Ativo |
| **`Slideshot` / `MCP Dashboards` / `AntV Chart` / `PDFSpark` / `Pagecast` / `Aesthetics Wiki` / `Excalidraw` / `Photopea` / `Pollinations`** | `stdio` / `http` | Ferramentas especializadas para apresentações, gráficos, PDFs, gravação de demos GIF/MP4 e moodboards. | ⏸️ Desmarcados por padrão |

> **Boa prática de performance com `claude-fcc`:** Mantenha marcados apenas os servidores essenciais do dia a dia (entre 8 e 12 MCPs). Cada servidor marcado injeta seus esquemas JSON em todas as requisições enviadas ao proxy; manter servidores específicos (como dashboards, slides ou moodboards) desmarcados até o momento de uso economiza tokens e aumenta a precisão do modelo na escolha das ferramentas.

---

## 📄 Configuração JSON Consolidada (`mcpServers`)

Modelo base para sincronização rápida no **Claude Code CLI** (`~/.claude.json` no Linux ou `%USERPROFILE%\.claude.json` no Windows):

```json
{
  "mcpServers": {
    "headroom": {
      "command": "headroom",
      "args": ["mcp", "serve"]
    },
    "playwright": {
      "command": "npx",
      "args": ["-y", "@playwright/mcp@latest"]
    },
    "context7": {
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp@latest"]
    },
    "github": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-github"],
      "env": {
        "GITHUB_PERSONAL_ACCESS_TOKEN": "seu_token_github_aqui"
      }
    },
    "filesystem": {
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "/caminho/para/seus/projetos"
      ]
    }
  }
}
```
