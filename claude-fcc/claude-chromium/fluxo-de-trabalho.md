# 🛡️ Arquitetura Isolada: Chromium-Agent (Arch Linux + Hyprland)

> Ambiente de navegação sandboxing dedicado exclusivamente a agentes de IA (Claude Code, OpenBot, Open Interpreter, OpenDevin), isolando sessões pessoais, sistema de arquivos e tráfego de rede.

---

## 📋 Visão Geral da Arquitetura

* **Ambiente alvo:** Arch Linux + Hyprland (Wayland)
* **Zen Browser:** Navegador pessoal exclusivo (`default-web-browser` e `$BROWSER`), mantendo contas, senhas e sessões reais totalmente isoladas.
* **Chromium-Agent:** Worker dedicado exclusivamente a agentes de IA, rodando em Wayland nativo com aceleração de GPU e controle via Chrome DevTools Protocol (CDP) em `127.0.0.1:9222`.
* **Isolamento de Sistema (`bwrap`):** O Bubblewrap mascara o `$HOME` real em RAM (`tmpfs`), expondo apenas `~/.config/chromium-agent` e `~/Downloads/agent-sandbox` (mapeado internamente como `~/Downloads`).
* **Isolamento de Rede (`Policy` + `Tinyproxy`):** Opera em modo *default-deny* — bloqueia qualquer site fora da allowlist, acessos `file://`, IPs locais e portas sensíveis, filtrando tráfego HTTP/HTTPS externo via proxy local (`127.0.0.1:8888`).

```mermaid
flowchart LR
    subgraph Host["Host (Arch Linux + Hyprland)"]
        Zen["Zen Browser\n(Uso Pessoal)"]
        Agents["Agentes IA\n(Claude Code / OpenBot)"]
        Proxy["Tinyproxy\n127.0.0.1:8888\n(FilterDefaultDeny)"]
        
        subgraph Sandbox["Bubblewrap Sandbox (bwrap)"]
            Chromium["Chromium-Agent\nWayland + GPU\nCDP :9222 (WS 9)"]
            FS["tmpfs $HOME\n+ agent-sandbox"]
            Policy["agent-policy.json\n(Read-Only)"]
        end
    end

    Agents -- "Playwright MCP / CDP" --> Chromium
    Chromium --- FS
    Chromium --- Policy
    Chromium -- "HTTP/HTTPS" --> Proxy
    Proxy -- "Apenas Allowlist" --> Internet((Internet))
    Chromium -. "Bypass Local" .-> LocalApp["localhost:3000"]
```

---

## ⚙️ Pré-requisitos e Preparação do Host

### 1. Instalação de Pacotes (Arch Linux)
```bash
sudo pacman -S --needed chromium bubblewrap tinyproxy python libnotify nodejs npm
```

### 2. Preparação de Diretórios e Permissões
O Bubblewrap exige que o ponto de montagem da política exista previamente no host e que `~/.local/bin` esteja no seu `$PATH`:

```bash
# Diretório vazio exigido pelo bwrap para montar a policy em read-only
sudo mkdir -p /etc/chromium/policies/managed

# Diretórios de execução e sandbox no usuário
mkdir -p ~/.local/bin ~/.config/systemd/user ~/Downloads/agent-sandbox
```

---

## ⚡ Cheat Sheet: Comandos e Atalhos

| Comando / Atalho | O que faz |
| :--- | :--- |
| `claude-web` | Sobe o Chromium-Agent (se offline), aguarda a porta `9222` e abre o Claude Code. |
| `claude-web --headless` | Mesmo fluxo acima, mas inicia o navegador em modo invisível (`--headless=new`). |
| `agent-browser` | Inicia manualmente o Chromium-Agent com interface na porta `127.0.0.1:9222`. |
| `agent-browser headless` | Inicia manualmente o Chromium-Agent sem janela gráfica. |
| `agent-browser reset` | Encerra o processo, apaga o perfil/cookies antigos e sobe uma sessão limpa. |
| `agent-browser clean` | Apenas encerra o processo e apaga `~/.config/chromium-agent`. |
| `agent-allow add <url>` | Libera um domínio (`https://`) ou porta local (`http://localhost:...`) e reinicia o proxy. |
| `agent-allow rm <url>` | Remove um domínio ou URL da lista branca e reinicia o proxy. |
| `agent-allow list` | Lista todas as URLs atualmente autorizadas. |
| `SUPER + A` | Alterna ida e volta entre o workspace atual (terminal) e o workspace `9` (Chromium-Agent). |
| `SUPER + SHIFT + A` | Executa `agent-browser reset` em segundo plano sem tirar o foco do terminal. |

---

## 🗂️ Arquivos de Configuração e Scripts

### 1. Navegador Padrão Pessoal (`~/.bashrc` ou `~/.zshrc`)
Garante que links abertos pelo sistema ou CLIs sempre abram no Zen Browser e que `~/.local/bin` esteja acessível:

```bash
export PATH="$HOME/.local/bin:$PATH"
export BROWSER="zen-browser"
xdg-settings set default-web-browser zen.desktop
```

### 2. Flags do Chromium (`~/.config/chromium-flags.conf`)
Habilita Wayland nativo, aceleração de GPU, desativa *background throttling* (evitando lentidão quando o navegador está oculto no workspace 9) e bloqueia popups de chaveiro:

```conf
--ozone-platform-hint=auto
--enable-wayland-ime
--ignore-gpu-blocklist
--enable-gpu-rasterization
--enable-zero-copy
--no-first-run
--no-default-browser-check
--disable-sync
--password-store=basic
--disable-background-timer-throttling
--disable-backgrounding-occluded-windows
--disable-renderer-backgrounding
```

### 3. Política de Sites e Portas (`~/.config/chromium-agent-policy.json`)
Montada em modo somente leitura dentro da sandbox em `/etc/chromium/policies/managed/agent-policy.json`:

```json
{
  "URLBlocklist": [
    "*"
  ],
  "URLAllowlist": [
    "[https://example.com](https://example.com)",
    "[https://docs.python.org](https://docs.python.org)",
    "[https://github.com](https://github.com)",
    "http://localhost:3000",
    "[http://127.0.0.1:3000](http://127.0.0.1:3000)"
  ],
  "ExplicitlyBlockedPorts": [
    "22",
    "25",
    "3306",
    "5432",
    "6379",
    "8080",
    "11434",
    "27017"
  ],
  "DeveloperToolsAvailability": 1
}
```

### 4. Filtro de Rede via Tinyproxy

* **Allowlist de domínios (`~/.config/tinyproxy-allowlist`):**
```regex
^example\.com$
^github\.com$
^docs\.python\.org$
```

* **Configuração do daemon (`~/.config/tinyproxy-agent.conf`):**
> **Nota:** O Tinyproxy não expande `$HOME` ou `~` na diretiva `Filter`. Substitua `SEU_USUARIO` pelo seu nome de usuário real.

```conf
Listen 127.0.0.1
Port 8888
Timeout 600
DefaultErrorFile "/usr/share/tinyproxy/default.html"
StatFile "/usr/share/tinyproxy/stats.html"
LogLevel Error
MaxClients 20
Allow 127.0.0.1
Filter "/home/SEU_USUARIO/.config/tinyproxy-allowlist"
FilterExtended On
FilterDefaultDeny Yes
ConnectPort 443
ConnectPort 80
```

* **Serviço Systemd de Usuário (`~/.config/systemd/user/tinyproxy-agent.service`):**
```ini
[Unit]
Description=Tinyproxy Allowlist Proxy para Chromium-Agent
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/tinyproxy -d -c %h/.config/tinyproxy-agent.conf
ExecReload=/usr/bin/kill -HUP $MAINPID
Restart=on-failure
RestartSec=2

[Install]
WantedBy=default.target
```

Ative o serviço após criar os arquivos:
```bash
systemctl --user daemon-reload
systemctl --user enable --now tinyproxy-agent.service
```

### 5. Launcher Sandbox Bubblewrap (`~/.local/bin/agent-browser`)
Permissão necessária: `chmod +x ~/.local/bin/agent-browser`

```bash
#!/usr/bin/env bash

PROFILE_DIR="$HOME/.config/chromium-agent"
SANDBOX_DOWNLOADS="$HOME/Downloads/agent-sandbox"
FLAGS_FILE="$HOME/.config/chromium-flags.conf"
POLICY_FILE="$HOME/.config/chromium-agent-policy.json"
PORT="9222"

RUNTIME_DIR="/run/user/$(id -u)"
WAYLAND_NAME="${WAYLAND_DISPLAY:-wayland-1}"
WAYLAND_SOCKET="${XDG_RUNTIME_DIR:-$RUNTIME_DIR}/$WAYLAND_NAME"

stop_agent() {
  pkill -f "$PROFILE_DIR" 2>/dev/null
  for _ in {1..30}; do
    pgrep -f "$PROFILE_DIR" >/dev/null 2>&1 || break
    sleep 0.1
  done
}

start_agent() {
  mkdir -p "$PROFILE_DIR" "$SANDBOX_DOWNLOADS"

  local mode_flag=()
  if [[ "$1" == "headless" ]]; then
    mode_flag=(--headless=new)
  fi

  bwrap \
    --ro-bind /usr /usr \
    --symlink usr/lib /lib \
    --symlink usr/lib /lib64 \
    --symlink usr/bin /bin \
    --symlink usr/bin /sbin \
    --ro-bind /etc /etc \
    --ro-bind /sys /sys \
    --proc /proc \
    --dev /dev \
    --dev-bind /dev/dri /dev/dri \
    --tmpfs /tmp \
    --tmpfs /run \
    --dir "$RUNTIME_DIR" \
    --ro-bind-try "$WAYLAND_SOCKET" "$RUNTIME_DIR/$WAYLAND_NAME" \
    --tmpfs "$HOME" \
    --dir "$HOME/.config" \
    --bind "$PROFILE_DIR" "$PROFILE_DIR" \
    --bind "$SANDBOX_DOWNLOADS" "$HOME/Downloads" \
    --ro-bind-try "$FLAGS_FILE" "$FLAGS_FILE" \
    --ro-bind-try "$POLICY_FILE" /etc/chromium/policies/managed/agent-policy.json \
    --unshare-pid \
    --unshare-ipc \
    --unshare-uts \
    --die-with-parent \
    --setenv XDG_RUNTIME_DIR "$RUNTIME_DIR" \
    --setenv WAYLAND_DISPLAY "$WAYLAND_NAME" \
    --setenv HOME "$HOME" \
    -- \
    chromium \
      --user-data-dir="$PROFILE_DIR" \
      --remote-debugging-port="$PORT" \
      --remote-debugging-address=127.0.0.1 \
      --proxy-server="[http://127.0.0.1:8888](http://127.0.0.1:8888)" \
      --proxy-bypass-list="localhost;127.0.0.1" \
      --class="Chromium-Agent" \
      "${mode_flag[@]}" >/dev/null 2>&1 &
}

case "$1" in
  headless)
    echo "Iniciando Chromium Worker isolado (headless) na porta $PORT..."
    start_agent headless
    ;;
  clean)
    stop_agent
    rm -rf "$PROFILE_DIR"
    echo "Perfil do Chromium Worker ($PROFILE_DIR) encerrado e limpo."
    ;;
  reset|restart)
    stop_agent
    rm -rf "$PROFILE_DIR"
    start_agent "$2"
    echo "Chromium Worker isolado limpo e reiniciado na porta $PORT."
    command -v notify-send >/dev/null 2>&1 && \
      notify-send -a "Chromium-Agent" "Sandbox reiniciada" "Sessão limpa ativa na porta $PORT."
    ;;
  *)
    echo "Iniciando Chromium Worker isolado com interface na porta $PORT..."
    start_agent
    ;;
esac
```

### 6. Gerenciador da Allowlist (`~/.local/bin/agent-allow`)
Permissão necessária: `chmod +x ~/.local/bin/agent-allow`

```bash
#!/usr/bin/env bash

POLICY_FILE="$HOME/.config/chromium-agent-policy.json"
TINYPROXY_FILE="$HOME/.config/tinyproxy-allowlist"

if [[ $# -lt 1 ]]; then
  echo "Uso: agent-allow {add|rm|list} [dominio_ou_url]"
  exit 1
fi

python3 - "$1" "$2" "$POLICY_FILE" "$TINYPROXY_FILE" << 'PY'
import json
import os
import re
import sys
from urllib.parse import urlparse

action = sys.argv[1]
raw_target = sys.argv[2] if len(sys.argv) > 2 else ""
policy_path = sys.argv[3]
tinyproxy_path = sys.argv[4]

default_policy = {
    "URLBlocklist": ["*"],
    "URLAllowlist": [],
    "ExplicitlyBlockedPorts": ["22", "25", "3306", "5432", "6379", "8080", "11434", "27017"],
    "DeveloperToolsAvailability": 1,
}

if os.path.exists(policy_path):
    with open(policy_path, "r", encoding="utf-8") as f:
        data = json.load(f)
else:
    data = default_policy

allowlist = data.setdefault("URLAllowlist", [])

def normalize_url(target: str) -> str:
    target = target.strip()
    if not target:
        return ""
    if "://" not in target:
        if target.startswith(("localhost", "127.0.0.1")):
            return f"http://{target}"
        return f"https://{target}"
    return target

def extract_host(url: str) -> str:
    return urlparse(url).hostname or ""

def sync_tinyproxy(urls):
    if not os.path.exists(tinyproxy_path):
        return
    hosts = []
    for item in urls:
        host = extract_host(item)
        if host and host not in ("localhost", "127.0.0.1"):
            escaped = "^" + re.escape(host) + "$"
            if escaped not in hosts:
                hosts.append(escaped)
    with open(tinyproxy_path, "w", encoding="utf-8") as f:
        f.write("\n".join(hosts) + ("\n" if hosts else ""))

if action in ("list", "ls"):
    if not allowlist:
        print("Nenhum domínio ou URL na allowlist.")
    else:
        print("URLs permitidas no Chromium-Agent:")
        for item in allowlist:
            print(f"  - {item}")
    sys.exit(0)

if not raw_target:
    print("Erro: informe um domínio ou URL.", file=sys.stderr)
    sys.exit(1)

normalized = normalize_url(raw_target)

if action == "add":
    if normalized in allowlist:
        print(f"Já está na lista: {normalized}")
    else:
        allowlist.append(normalized)
        with open(policy_path, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
            f.write("\n")
        sync_tinyproxy(allowlist)
        print(f"Adicionado: {normalized}")

elif action in ("rm", "remove", "del"):
    before = len(allowlist)
    allowlist[:] = [
        item for item in allowlist
        if item != normalized and item != raw_target and extract_host(item) != raw_target
    ]
    if len(allowlist) == before:
        print(f"Não encontrado na lista: {raw_target}")
    else:
        with open(policy_path, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
            f.write("\n")
        sync_tinyproxy(allowlist)
        print(f"Removido: {raw_target}")
else:
    print(f"Ação inválida: {action}. Use add, rm ou list.", file=sys.stderr)
    sys.exit(1)
PY

if [[ "$1" == "add" || "$1" == "rm" || "$1" == "remove" || "$1" == "del" ]]; then
  if systemctl --user is-active --quiet tinyproxy-agent.service; then
    systemctl --user restart tinyproxy-agent.service
  fi
fi
```

### 7. Wrapper Claude Code (`~/.local/bin/claude-web`)
Permissão necessária: `chmod +x ~/.local/bin/claude-web`

```bash
#!/usr/bin/env bash

PORT="9222"
CDP_URL="[http://127.0.0.1](http://127.0.0.1):$PORT/json/version"
HEADLESS=false
CLAUDE_ARGS=()

for arg in "$@"; do
  if [[ "$arg" == "--headless" ]]; then
    HEADLESS=true
  else
    CLAUDE_ARGS+=("$arg")
  fi
done

if ! curl -sf "$CDP_URL" >/dev/null 2>&1; then
  if [[ "$HEADLESS" == true ]]; then
    agent-browser headless
  else
    agent-browser
  fi

  for _ in {1..25}; do
    if curl -sf "$CDP_URL" >/dev/null 2>&1; then
      break
    fi
    sleep 0.2
  done
fi

exec claude "${CLAUDE_ARGS[@]}"
```

### 8. Registro do Playwright MCP (`~/.claude.json`)
Conecta o servidor MCP do Playwright diretamente à instância isolada na porta `9222`:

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

### 9. Regras e Atalhos no Hyprland (`~/.config/hypr/chromium-agent.lua`)
Carregado no `hyprland.conf` com `exec = lua ~/.config/hypr/chromium-agent.lua`:

```lua
local home = os.getenv("HOME")

local cmds = {
  "keyword windowrulev2 workspace 9 silent, class:^(Chromium-Agent)$",
  "keyword windowrulev2 noinitialfocus, class:^(Chromium-Agent)$",
  "keyword binds:workspace_back_and_forth true",
  "keyword bind SUPER, A, workspace, 9",
  "keyword bind SUPER SHIFT, A, exec, " .. home .. "/.local/bin/agent-browser reset",
}

os.execute("hyprctl --batch '" .. table.concat(cmds, " ; ") .. "'")
```

---

## 🔍 Checklist Rápido de Validação

* **Endpoint CDP:** `curl -s http://127.0.0.1:9222/json/version` retorna o JSON do Chromium.
* **Proxy Systemd:** `systemctl --user status tinyproxy-agent.service` exibe `active (running)`.
* **Sandbox de Arquivos:** Abrir `file:///home/` dentro do Chromium-Agent exibe apenas `.config` (perfil/flags) e `Downloads` (`~/Downloads/agent-sandbox`).
* **Políticas Ativas:** Acessar `chrome://policy` exibe `URLBlocklist`, `URLAllowlist` e `ExplicitlyBlockedPorts` com status `OK`.
* **GPU e Wayland:** Acessar `chrome://gpu` confirma `Ozone platform: wayland` e aceleração de hardware ativa.

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| `bwrap: Can't bind mount ... agent-policy.json` | O diretório `/etc/chromium/policies/managed` não existe no host | Execute `sudo mkdir -p /etc/chromium/policies/managed` |
| `tinyproxy-agent.service` falha ao iniciar | Caminho inválido na diretiva `Filter` | Verifique se substituiu `SEU_USUARIO` pelo caminho absoluto correto em `tinyproxy-agent.conf` |
| `claude-web` não sobe o navegador | `~/.local/bin` não está no `$PATH` | Adicione `export PATH="$HOME/.local/bin:$PATH"` ao seu `~/.bashrc` ou `~/.zshrc` \vert{} \vert{} Janela abre fora do Wayland ou sem aceleração \vert{} Socket Wayland diferente de `wayland-1` \vert{} Verifique `echo $WAYLAND_DISPLAY` e confirme que `/dev/dri` tem permissão de acesso |
