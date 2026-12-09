#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  echo "Erro: execute este script como seu usuário normal, não como root."
  exit 1
fi

echo "==> [1/8] Instalando pacotes necessários no Arch Linux..."
sudo pacman -S --needed --noconfirm chromium bubblewrap tinyproxy lua curl python jq

echo "==> [2/8] Preparando diretórios de isolamento..."
mkdir -p \
  "$HOME/.local/bin" \
  "$HOME/.config/systemd/user" \
  "$HOME/.config/chromium-agent" \
  "$HOME/Downloads/agent-sandbox"

echo "==> [3/8] Configurando Zen Browser como navegador padrão e variáveis de shell..."
for desktop_file in zen.desktop zen-browser.desktop; do
  if [[ -f "/usr/share/applications/$desktop_file" ]]; then
    xdg-settings set default-web-browser "$desktop_file" 2>/dev/null || true
    break
  fi
done

for rc_file in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [[ -f "$rc_file" ]]; then
    grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$rc_file" || \
      echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc_file"
    grep -qxF 'export BROWSER="zen-browser"' "$rc_file" || \
      echo 'export BROWSER="zen-browser"' >> "$rc_file"
  fi
done

echo "==> [4/8] Gerando flags do Chromium e políticas de bloqueio/allowlist..."
cat << 'EOF' > "$HOME/.config/chromium-flags.conf"
--enable-wayland-ime
--no-first-run
--no-default-browser-check
--disable-sync
--password-store=basic
--disable-background-timer-throttling
--disable-backgrounding-occluded-windows
--disable-renderer-backgrounding
EOF

cat << 'EOF' > "$HOME/.config/chromium-agent-policy.json"
{
  "URLBlocklist": [
    "*"
  ],
  "URLAllowlist": [
    "https://example.com",
    "https://docs.python.org",
    "https://github.com",
    "http://localhost:3000",
    "http://127.0.0.1:3000"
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
EOF

echo "==> [5/8] Configurando Tinyproxy e serviço systemd de usuário..."
cat << 'EOF' > "$HOME/.config/tinyproxy-allowlist"
^example\.com$
^github\.com$
^docs\.python\.org$
EOF

cat << EOF > "$HOME/.config/tinyproxy-agent.conf"
Listen 127.0.0.1
Port 8888
Timeout 600
DefaultErrorFile "/usr/share/tinyproxy/default.html"
StatFile "/usr/share/tinyproxy/stats.html"
LogLevel Error
MaxClients 20
Allow 127.0.0.1
Filter "$HOME/.config/tinyproxy-allowlist"
FilterExtended On
FilterDefaultDeny Yes
ConnectPort 443
ConnectPort 80
EOF

cat << 'EOF' > "$HOME/.config/systemd/user/tinyproxy-agent.service"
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
EOF

pkill -f "tinyproxy-agent.conf" 2>/dev/null || true
systemctl --user daemon-reload
systemctl --user enable --now tinyproxy-agent.service

echo "==> [6/8] Instalando scripts agent-browser, agent-allow e claude-web..."
cat << 'EOF' > "$HOME/.local/bin/agent-browser"
#!/usr/bin/env bash

PROFILE_DIR="$HOME/.config/chromium-agent"
SANDBOX_DOWNLOADS="$HOME/Downloads/agent-sandbox"
FLAGS_FILE="$HOME/.config/chromium-flags.conf"
POLICY_FILE="$HOME/.config/chromium-agent-policy.json"
LOG_FILE="/tmp/chromium-agent.log"
PORT="9222"

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
WAYLAND_NAME="${WAYLAND_DISPLAY:-}"

if [[ -z "$WAYLAND_NAME" ]]; then
  for sock in "$RUNTIME_DIR"/wayland-*; do
    if [[ -S "$sock" && "$sock" != *.lock ]]; then
      WAYLAND_NAME="$(basename "$sock")"
      break
    fi
  done
fi
WAYLAND_NAME="${WAYLAND_NAME:-wayland-1}"

stop_agent() {
  pkill -f "user-data-dir=$PROFILE_DIR" 2>/dev/null || true
  for _ in {1..30}; do
    pgrep -f "user-data-dir=$PROFILE_DIR" >/dev/null 2>&1 || break
    sleep 0.1
  done
}

run_bwrap() {
  local mode="${1:-}"
  local fg="${2:-false}"
  local mode_flag=()
  local ozone_platform="wayland"

  if [[ "$mode" == "headless" ]]; then
    mode_flag=(--headless=new)
  elif [[ "$mode" == "x11" ]]; then
    ozone_platform="x11"
  fi

  mkdir -p "$PROFILE_DIR" "$SANDBOX_DOWNLOADS"

  local etc_binds=()
  for item in /etc/*; do
    [[ "$item" == "/etc/chromium" ]] && continue
    etc_binds+=(--ro-bind-try "$item" "$item")
  done

  local wayland_binds=()
  for sock in "$RUNTIME_DIR"/wayland-*; do
    [[ -S "$sock" ]] && wayland_binds+=(--ro-bind-try "$sock" "$sock")
  done

  local x11_binds=()
  [[ -d /tmp/.X11-unix ]] && x11_binds+=(--ro-bind-try /tmp/.X11-unix /tmp/.X11-unix)
  [[ -n "${XAUTHORITY:-}" && -f "$XAUTHORITY" ]] && x11_binds+=(--ro-bind-try "$XAUTHORITY" "$XAUTHORITY")

  local cmd=(
    bwrap
      --ro-bind /usr /usr
      --symlink usr/lib /lib
      --symlink usr/lib /lib64
      --symlink usr/bin /bin
      --symlink usr/bin /sbin
      --tmpfs /etc
      "${etc_binds[@]}"
      --ro-bind /sys /sys
      --ro-bind-try /var/cache/fontconfig /var/cache/fontconfig
      --proc /proc
      --dev /dev
      --dev-bind-try /dev/dri /dev/dri
      --tmpfs /tmp
      --tmpfs /run
      --ro-bind-try /run/udev /run/udev
      --dir "$RUNTIME_DIR"
      "${wayland_binds[@]}"
      "${x11_binds[@]}"
      --tmpfs "$HOME"
      --dir "$HOME/.config"
      --bind "$PROFILE_DIR" "$PROFILE_DIR"
      --bind "$SANDBOX_DOWNLOADS" "$HOME/Downloads"
      --ro-bind-try "$FLAGS_FILE" "$FLAGS_FILE"
      --ro-bind-try "$POLICY_FILE" /etc/chromium/policies/managed/agent-policy.json
      --unshare-pid
      --unshare-ipc
      --unshare-uts
      --setenv XDG_RUNTIME_DIR "$RUNTIME_DIR"
      --setenv WAYLAND_DISPLAY "$WAYLAND_NAME"
      --setenv DISPLAY "${DISPLAY:-:0}"
      --setenv XAUTHORITY "${XAUTHORITY:-}"
      --setenv HOME "$HOME"
      --
      chromium
        --no-sandbox
        --disable-gpu
        --disable-gpu-compositing
        --use-gl=angle
        --use-angle=swiftshader
        --ozone-platform="$ozone_platform"
        --user-data-dir="$PROFILE_DIR"
        --remote-debugging-port="$PORT"
        --remote-debugging-address=127.0.0.1
        --proxy-server="http://127.0.0.1:8888"
        --proxy-bypass-list="localhost;127.0.0.1"
        --class="Chromium-Agent"
        "${mode_flag[@]}"
  )

  if [[ "$fg" == "true" ]]; then
    "${cmd[@]}"
  else
    : > "$LOG_FILE"
    nohup "${cmd[@]}" </dev/null >"$LOG_FILE" 2>&1 &
    disown 2>/dev/null || true
  fi
}

start_and_verify() {
  run_bwrap "${1:-}" false

  for _ in {1..30}; do
    if curl -sf "http://127.0.0.1:$PORT/json/version" >/dev/null 2>&1; then
      echo "Chromium-Agent ativo na porta $PORT."
      return 0
    fi
    sleep 0.2
  done

  echo "Erro: o Chromium-Agent não respondeu na porta $PORT. Log:" >&2
  cat "$LOG_FILE" >&2
  return 1
}

case "${1:-}" in
  debug)
    echo "Iniciando Chromium Worker em modo DEBUG (Wayland: $WAYLAND_NAME)..."
    run_bwrap "" true
    ;;
  headless)
    echo "Iniciando Chromium Worker isolado (headless) na porta $PORT..."
    start_and_verify headless
    ;;
  x11)
    stop_agent
    echo "Iniciando Chromium Worker via XWayland na porta $PORT..."
    start_and_verify x11
    ;;
  clean)
    stop_agent
    rm -rf "$PROFILE_DIR"
    echo "Perfil do Chromium Worker ($PROFILE_DIR) encerrado e limpo."
    ;;
  reset|restart)
    stop_agent
    rm -rf "$PROFILE_DIR"
    start_and_verify "${2:-}"
    command -v notify-send >/dev/null 2>&1 && \
      notify-send -a "Chromium-Agent" "Sandbox reiniciada" "Sessão limpa ativa na porta $PORT."
    ;;
  *)
    echo "Iniciando Chromium Worker isolado com interface na porta $PORT..."
    start_and_verify
    ;;
esac
EOF

cat << 'EOF' > "$HOME/.local/bin/agent-allow"
#!/usr/bin/env bash

POLICY_FILE="$HOME/.config/chromium-agent-policy.json"
TINYPROXY_FILE="$HOME/.config/tinyproxy-allowlist"

if [[ $# -lt 1 ]]; then
  echo "Uso: agent-allow {add|rm|list} [dominio_ou_url]"
  exit 1
fi

python3 - "$1" "${2:-}" "$POLICY_FILE" "$TINYPROXY_FILE" << 'PY'
import json
import os
import re
import sys
from urllib.parse import urlparse

action = sys.argv[1]
raw_target = sys.argv[2]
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
EOF

cat << 'EOF' > "$HOME/.local/bin/claude-web"
#!/usr/bin/env bash

PORT="9222"
CDP_URL="http://127.0.0.1:$PORT/json/version"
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
EOF

chmod +x \
  "$HOME/.local/bin/agent-browser" \
  "$HOME/.local/bin/agent-allow" \
  "$HOME/.local/bin/claude-web"

echo "==> [7/8] Registrando Playwright MCP no Claude Code (se instalado)..."
if command -v claude >/dev/null 2>&1; then
  claude mcp remove playwright --scope user >/dev/null 2>&1 || true
  claude mcp add --transport stdio --scope user playwright -- \
    npx -y @playwright/mcp@latest --cdp-endpoint http://127.0.0.1:9222
else
  echo "Aviso: CLI 'claude' não encontrada no PATH; pulei o registro automático do MCP."
fi

echo "==> [8/8] Configurando regras e atalhos Lua no Hyprland..."
if [[ -d "$HOME/.config/hypr" ]]; then
  cat << 'EOF' > "$HOME/.config/hypr/chromium-agent.lua"
hl.config({
    binds = {
        workspace_back_and_forth = true,
    },
})

hl.window_rule({
    name = "chromium-agent-ws9",
    match = { class = "^(Chromium-Agent|chromium)$" },
    workspace = "9 silent",
    no_initial_focus = true,
})

hl.bind("SUPER + backslash", hl.dsp.focus({ workspace = 9 }))
hl.bind("SUPER + SHIFT + backslash", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/agent-browser reset"))
EOF

  HYPR_LUA="$HOME/.config/hypr/hyprland.lua"
  if [[ -f "$HYPR_LUA" ]]; then
    grep -qxF 'dofile(os.getenv("HOME") .. "/.config/hypr/chromium-agent.lua")' "$HYPR_LUA" || \
      printf '\n-- Chromium-Agent (Workspace 9 + Atalhos)\ndofile(os.getenv("HOME") .. "/.config/hypr/chromium-agent.lua")\n' >> "$HYPR_LUA"
  fi
fi

echo ""
echo "=========================================================="
echo " Instalação Linux concluída com sucesso!"
echo "=========================================================="
echo "1. Recarregue seu shell: source ~/.bashrc (ou ~/.zshrc)"
echo "2. Teste o proxy:        systemctl --user status tinyproxy-agent.service"
echo "3. Inicie o agente:      claude-web"
echo "4. Atalhos Hyprland:     SUPER + \\ (workspace 9) | SUPER + SHIFT + \\ (reset)"
