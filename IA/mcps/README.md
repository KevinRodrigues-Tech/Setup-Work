# 🔌 Stack de MCPs Essenciais — Vibe Coding (Claude)

> Catálogo completo dos servidores **MCP (Model Context Protocol)** utilizados no fluxo de Vibe Coding com **Claude Code CLI** e **Claude Desktop** — organizados por etapa do projeto (pesquisa, UI/UX, testes visuais, banco de dados, geração de mídia e deploy).

* **Categoria:** Vibe Coding / Model Context Protocol (MCP) / Automação Web
* **Plataformas:** Linux (Arch / Bash / Zsh) | Windows (PowerShell / CMD) | Claude Desktop & Web
* **Arquivo de referência:** `vibe-coding/mcps-essenciais.md`

---

## 📋 Visão Geral da Stack MCP

```mermaid
flowchart LR
    Claude["🧠 Claude Code / Desktop"]

    subgraph C1["1. Pesquisa & UI Patterns"]
        M21["21st.dev MCP\n(Componentes React/Tailwind)"]
        MPX["Perplexity MCP\n(Busca Web em Tempo Real)"]
        MC7["Context7 MCP\n(Docs Oficiais Atualizadas)"]
    end

    subgraph C2["2. Navegador & QA Visual"]
        MPW["Playwright / Chrome DevTools\n(E2E, Layout & Responsividade)"]
    end

    subgraph C3["3. Dados & Backend"]
        MSB["Supabase / Postgres / SQLite\n(Schema, SQL, Auth & Migrations)"]
    end

    subgraph C4["4. Mídia & Assets"]
        MGL["Glif MCP\n(Imagens, Vídeos & Áudio)"]
    end

    subgraph C5["5. Código & Deploy"]
        MGH["GitHub MCP\n(Branches, PRs & Issues)"]
        MVC["Vercel MCP\n(Deploy & Logs)"]
        MFS["Filesystem MCP\n(Leitura/Escrita Local)"]
    end

    Claude --> C1
    Claude --> C2
    Claude --> C3
    Claude --> C4
    Claude --> C5
```

---

## ⚙️ Pré-requisitos e Diferenças Entre Linux e Windows

1. **Node.js (v20+) e `npx` instalados** no sistema para servidores locais (`stdio`).
2. **Servidores Remotos (`--transport http`):** Sempre que disponível, prefira o transporte HTTP remoto (Context7, Perplexity, Supabase, Glif, Vercel, GitHub). Ele funciona de forma idêntica no **Linux**, **Windows** e **Claude Desktop/Web**, sem abrir processos locais extras.
3. **Nota para Windows (`stdio` manual):** Se configurar servidores locais manualmente no JSON do **Claude Desktop** no Windows, utilize `"command": "cmd"` com `"args": ["/c", "npx", "-y", "pacote"]`. No **Linux**, use `"command": "npx"` diretamente.

---

## 🛠️ Instalação e Configuração por Categoria

### 1️⃣ Criação e Pesquisa de Referências

#### 🎨 21st.dev MCP (Antigo Magic MCP — Padrões e Componentes Web)
Busca e instala componentes modernos (React + Tailwind + Shadcn) e gera variações de interface direto no projeto.

```bash
# Opção A: Via CLI oficial (configura automaticamente o cliente Claude)
npx @21st-dev/cli@latest init --client claude

# Opção B: Como Plugin no Claude Code
claude plugin marketplace add 21st-dev/claude-code-plugin
claude plugin install 21st@21st
```
> **Autenticação:** Execute `21st login` no terminal ou defina a variável de ambiente `API_KEY_21ST` gerada em [21st.dev/mcp](https://21st.dev/mcp).

---

#### 🔍 Perplexity MCP (Pesquisas em Tempo Real)
Permite consultar soluções, erros recentes e documentações na web em tempo real sem sair do terminal.

```bash
# Opção A: Servidor HTTP remoto oficial (recomendado)
claude mcp add --scope user --transport http perplexity [https://api.perplexity.ai/mcp](https://api.perplexity.ai/mcp)
# Dentro do Claude Code, rode /mcp para autenticar (ou passe --header "Authorization: Bearer SEU_TOKEN")

# Opção B: Servidor local via npx (requer PERPLEXITY_API_KEY no ambiente)
claude mcp add --scope user perplexity --env PERPLEXITY_API_KEY="sua_chave_aqui" -- npx -y @perplexity-ai/mcp-server
```

---

#### 📚 Context7 MCP (Documentações Oficiais Atualizadas)
Injeta exemplos de código e assinaturas de API da versão exata das bibliotecas (Next.js, Astro, Tailwind, Motion, Supabase), eliminando alucinações com sintaxes antigas.

```bash
# Opção A: Setup interativo oficial (OAuth + Skill automática)
npx ctx7 setup --claude

# Opção B: Registro direto via HTTP remoto
claude mcp add --scope user --transport http context7 [https://mcp.context7.com/mcp](https://mcp.context7.com/mcp)
```
> **Dica de uso:** Adicione `use context7` ao final do prompt sempre que pedir código envolvendo bibliotecas recentes.

---

### 2️⃣ Testes Visuais e Interação no Navegador

Escolha **um** dos dois abaixo conforme a necessidade do projeto (ou alterne conforme o tipo de validação):

#### 🎭 Playwright MCP (Automação E2E, Cliques e Responsividade)
Permite que o Claude abra páginas, preencha formulários, clique em botões, tire screenshots e valide viewports mobile/desktop.

```bash
# Modo padrão (gerencia o próprio navegador)
claude mcp add --scope user playwright -- npx -y @playwright/mcp@latest

# Modo Isolado (Linux / Hyprland — conectado ao Chromium-Agent na porta 9222)
claude mcp add --scope user playwright -- npx -y @playwright/mcp@latest --cdp-endpoint [http://127.0.0.1:9222](http://127.0.0.1:9222)
```

#### 🔧 Chrome DevTools MCP (Alternativa — Performance, LCP, Console e Rede)
Ideal quando o foco for inspecionar erros de console, requisições de rede, cookies de autenticação e métricas Core Web Vitals.

```bash
claude mcp add --scope user chrome-devtools -- npx -y chrome-devtools-mcp@latest
```

---

### 3️⃣ Banco de Dados e Backend do Site

#### ⚡ Supabase MCP (Postgres, Auth, Migrations e Edge Functions)
Conecta o Claude diretamente ao seu projeto Supabase para inspecionar tabelas, criar migrations, ajustar políticas RLS e gerenciar autenticação.

```bash
# Registro via HTTP remoto oficial (escopo por projeto recomendado)
claude mcp add --scope project --transport http supabase "[https://mcp.supabase.com/mcp](https://mcp.supabase.com/mcp)"
```
1. Abra o Claude Code no terminal (`claude`).
2. Execute `/mcp`, selecione **supabase** e clique em **Authenticate** para autorizar via navegador.

> **🛡️ Regra de Segurança (Produção):** Para evitar alterações acidentais em bancos de produção, restrinja a URL ao projeto específico e ative o modo somente leitura:
> `https://mcp.supabase.com/mcp?project_ref=SEU_PROJECT_ID&read_only=true`

#### 🗄️ Alternativas Locais (PostgreSQL / SQLite)
Caso o projeto utilize banco local sem Supabase:
```bash
# PostgreSQL local
claude mcp add --scope project postgres -- npx -y @modelcontextprotocol/server-postgres "postgresql://usuario:senha@localhost:5432/meu_banco"

# SQLite local (requer uv / uvx)
claude mcp add --scope project sqlite -- uvx mcp-server-sqlite --db-path ./data/database.db
```

---

### 4️⃣ Geração de Recursos Visuais

#### ✨ Glif MCP (Imagens, Ilustrações, Vídeo e Áudio)
Permite gerar imagens, ilustrações, assets de UI e mídias dinâmicas diretamente durante a construção do layout.

```bash
# Opção A: Servidor HTTP remoto (escopo global do usuário)
claude mcp add --scope user --transport http glif [https://glif.app/api/mcp](https://glif.app/api/mcp)

# Opção B: Plugin completo (inclui skills de produto, ads e thumbnails)
claude plugin marketplace add glifxyz/glif-mcp-server
claude plugin install glif@glif
```
> Após instalar, execute `/mcp` dentro do Claude Code para vincular sua conta Glif via OAuth.

---

### 5️⃣ Controle de Código e Publicação

#### 🐙 GitHub MCP (Versionamento, Branches e Pull Requests)
Permite criar repositórios, gerenciar branches, abrir Pull Requests, revisar diffs e consultar issues sem sair do fluxo.

```bash
# Instalação oficial via plugin da Anthropic
claude plugin install github@claude-plugins-official
```
*(Na primeira chamada de ferramenta do GitHub, o Claude solicitará a autenticação OAuth da sua conta).*

---

#### ▲ Vercel MCP (Deploy e Diagnóstico de Build)
Coloca o site no ar, vincula projetos, consulta logs de build e verifica previews diretamente pelo terminal.

```bash
# Instale a CLI da Vercel se ainda não tiver: npm i -g vercel
vercel login

# Configura o Vercel MCP automaticamente para o Claude Code
vercel mcp --clients "Claude Code"
```
> Depois de rodar o comando, abra o Claude Code e execute `/mcp` para concluir a autorização.

---

#### 📂 Filesystem MCP (Acesso Controlado a Arquivos)
Concede leitura e escrita explícita em diretórios autorizados da máquina.

> **Quando configurar:** O **Claude Code CLI** já possui ferramentas nativas de leitura/edição na pasta do projeto. Use o **Filesystem MCP** principalmente no **Claude Desktop** ou quando precisar dar acesso explícito a pastas externas (ex.: biblioteca de assets ou pasta compartilhada `PKG`).

```json
{
  "mcpServers": {
    "filesystem": {
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "/caminho/para/sua/pasta-autorizada"
      ]
    }
  }
}
```

---

## ⚡ Cheat Sheet de Gerenciamento MCP (Claude Code)

| Comando | Onde Executar | O que faz |
| :--- | :--- | :--- |
| `claude mcp list` | Terminal | Lista todos os servidores MCP configurados e seus status. |
| `claude mcp get <nome>` | Terminal | Exibe detalhes, transporte e variáveis de um servidor específico. |
| `claude mcp remove <nome>` | Terminal | Remove um servidor MCP da configuração atual. |
| `/mcp` | Dentro do Claude Code | Abre o painel interativo para autenticar (OAuth), reconectar ou desativar MCPs. |
| `--scope user` | Flag no `claude mcp add` | Salva o MCP globalmente (`~/.claude.json`) para todos os projetos. |
| `--scope project` | Flag no `claude mcp add` | Salva no `.mcp.json` na raiz do repositório (ideal para bancos e projetos específicos). |

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| Servidor HTTP (`Supabase`, `Glif`, `Vercel`) mostra *Needs authentication* | Sessão OAuth ainda não concluída no terminal | Execute `claude` em um terminal comum (fora de extensões de IDE), digite `/mcp` e selecione **Authenticate** |
| Servidor `npx` falha ao iniciar no Windows | JSON chamando `npx` diretamente sem o wrapper `cmd` | Altere `"command": "npx"` para `"command": "cmd"` e adicione `"/c", "npx"` no início de `"args"` |
| `Playwright MCP` abre janela fora da sandbox no Arch Linux | Comando configurado sem a flag `--cdp-endpoint` | Adicione `--cdp-endpoint http://127.0.0.1:9222` e garanta que o `agent-browser` está ativo |
| Excesso de ferramentas MCP deixando o contexto lento | Muitos servidores globais carregados simultaneamente em projetos simples | Use `--scope project` para MCPs pesados (como Supabase) ou desative temporariamente via `/mcp` dentro da sessão |
