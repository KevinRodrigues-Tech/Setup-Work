## 🤖 Conectando Outros Agentes ao Chromium-Agent (Porta `9222`)

Como o `Chromium-Agent` expõe o **Chrome DevTools Protocol (CDP)** exclusivamente em `http://127.0.0.1:9222`, qualquer agente pode reutilizar a mesma instância isolada (herdando a sandbox `bwrap` e a allowlist do `Tinyproxy`) sem abrir navegadores paralelos desprotegidos.

| Agente | Método de Conexão | Arquivo / Configuração Principal |
| :--- | :--- | :--- |
| **Claude Code** | MCP (`@playwright/mcp`) | `~/.claude.json` |
| **OpenBot** | MCP (`@playwright/mcp`) | Configuração de servidores MCP do cliente |
| **Open Interpreter** | Python Playwright (`connect_over_cdp`) | `~/.config/open-interpreter/profiles/default.yaml` |
| **OpenDevin / OpenHands** | MCP (`stdio_servers`) ou Playwright CDP | `~/.openhands/config.toml` (ou UI *MCP Servers*) |

---

### 1. OpenBot (via Playwright MCP)

O OpenBot utiliza o mesmo padrão de registro MCP do Claude Code para delegar ações de navegação ao `Chromium-Agent`.

1. **Adicione o servidor `playwright` na configuração MCP do OpenBot:**

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": [
        "-y",
        "@playwright/mcp@latest",
        "--cdp-endpoint",
        "[http://127.0.0.1:9222](http://127.0.0.1:9222)"
      ]
    }
  }
}
```

2. **Garanta que o worker esteja ativo antes de acionar tarefas web no OpenBot:**

```bash
# Sobe com janela no workspace 9
agent-browser

# Ou em modo invisível
agent-browser headless
```

---

### 2. Open Interpreter (via Playwright CDP + Profile)

O Open Interpreter executa código Python localmente em vez de usar servidores MCP por padrão. Sem uma instrução explícita, ele tentará abrir uma janela comum do Chrome/Firefox fora da sandbox `bwrap`.

#### Passo 1: Instalar o cliente Python do Playwright no ambiente do Open Interpreter
```bash
pip install playwright
```
> **Nota:** Não é necessário rodar `playwright install chromium`, pois o agente usará o binário já isolado pelo `agent-browser`.

#### Passo 2: Configurar o Perfil (`~/.config/open-interpreter/profiles/default.yaml`)
Adicione regras em `custom_instructions` para obrigar o Open Interpreter a anexar-se à porta `9222`:

```yaml
custom_instructions: |
  Sempre que precisar acessar páginas web, fazer scraping ou automatizar o navegador:
  1. NUNCA inicie uma nova instância do navegador (não use p.chromium.launch()).
  2. Conecte-se obrigatoriamente ao Chromium-Agent isolado via CDP usando Playwright:
     from playwright.sync_api import sync_playwright
     with sync_playwright() as p:
         browser = p.chromium.connect_over_cdp("[http://127.0.0.1:9222](http://127.0.0.1:9222)")
         context = browser.contexts[0]
         page = context.new_page()
         # execute as ações na página
         page.close()
  3. Lembre-se de que o acesso à rede é restrito por allowlist; se um domínio falhar, informe a URL bloqueada para que seja adicionada via `agent-allow add <url>`.
```

#### Passo 3: Criar o wrapper `interpreter-web` (`~/.local/bin/interpreter-web`)
Permissão necessária: `chmod +x ~/.local/bin/interpreter-web`

```bash
#!/usr/bin/env bash

PORT="9222"
CDP_URL="[http://127.0.0.1](http://127.0.0.1):$PORT/json/version"

if ! curl -sf "$CDP_URL" >/dev/null 2>&1; then
  agent-browser headless
  for _ in {1..25}; do
    curl -sf "$CDP_URL" >/dev/null 2>&1 && break
    sleep 0.2
  done
fi

exec interpreter "$@"
```

---

### 3. OpenDevin / OpenHands (via MCP e Docker)

O **OpenDevin** (atualmente mantido como **OpenHands**) pode rodar tanto localmente via CLI quanto em containers Docker. A configuração varia conforme o modo de execução:

#### Cenário A: Execução Local (CLI / Agent Canvas)
Adicione o servidor `@playwright/mcp` no arquivo `~/.openhands/config.toml` (ou diretamente na interface web em **Settings / Customize > MCP Servers**):

```toml
[mcp]
stdio_servers = [
  { name = "playwright", command = "npx", args = ["-y", "@playwright/mcp@latest", "--cdp-endpoint", "[http://127.0.0.1:9222](http://127.0.0.1:9222)"] }
]
```

#### Cenário B: Execução via Docker (Atenção ao Loopback `127.0.0.1`)
Por segurança, o `Chromium-Agent` escuta apenas em `127.0.0.1:9222` no host Arch Linux. Dentro de um container Docker padrão (rede *bridge*), `127.0.0.1` aponta para o próprio container, causando falha de conexão.

Escolha uma das abordagens abaixo para expor a porta `9222` com segurança ao container:

* **Opção 1 — Iniciar o container OpenHands com `--network=host` (mais simples):**
```bash
docker run -it --rm \
  --network=host \
  -e SANDBOX_RUNTIME_CONTAINER_IMAGE=docker.all-hands.dev/all-hands-ai/runtime:latest \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v ~/.openhands:/.openhands \
  --name openhands-app \
  docker.all-hands.dev/all-hands-ai/openhands:latest
```

* **Opção 2 — Ponte TCP temporária com `socat` para a interface `docker0` (sem `--network=host`):**
  Se preferir manter o isolamento de rede do container, encaminhe apenas a porta `9222` da interface bridge do Docker (`172.17.0.1`) para o loopback do host:
```bash
# Instale o socat se necessário: sudo pacman -S socat
socat TCP-LISTEN:9222,bind=172.17.0.1,fork,reuseaddr TCP:127.0.0.1:9222 &
```
  Dentro do OpenHands, configure o endpoint CDP como `http://host.docker.internal:9222` (adicionando `--add-host=host.docker.internal:host-gateway` no `docker run`).

---

### ⚠️ Boas Práticas ao Compartilhar a Porta `9222`

* **Evite comandos simultâneos:** Como todos os agentes controlam o mesmo perfil (`~/.config/chromium-agent`), execute tarefas de navegação em um agente por vez para evitar disputa de foco entre abas.
* **Limpeza entre projetos:** Sempre que alternar de contexto ou de agente (ex.: sair do OpenHands e iniciar uma tarefa no Claude Code), pressione `SUPER + SHIFT + A` ou rode `agent-browser reset` para descartar cookies, `localStorage` e abas residuais da sessão anterior.
