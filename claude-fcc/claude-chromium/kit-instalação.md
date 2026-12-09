# ⚡ Quickstart — Kit de Instalação Rápida (Linux & Windows)

Este arquivo contém os scripts **bootstrap idempotentes** para provisionar automaticamente toda a arquitetura do **Chromium-Agent** (perfil isolado na porta `127.0.0.1:9222`, bloqueio *default-deny*, gerenciador `agent-allow`, wrapper `claude-web` e integração com Playwright MCP).

> [!NOTE]
> Ambos os scripts podem ser executados mais de uma vez sem duplicar entradas no `PATH`, arquivos de configuração ou regras do gerenciador de janelas.

---

## 🐧 1. Linux — Arch Linux + Hyprland (`setup-chromium-agent.sh`)

### Execução Rápida

Salve o bloco abaixo como `setup-chromium-agent.sh`, dê permissão de execução e rode como **usuário normal** (não como `root`):

```bash
chmod +x setup-chromium-agent.sh
./setup-chromium-agent.sh
```

### Código Completo (`setup-chromium-agent.sh`)

```bash
#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  echo "Erro: execute este script como seu usuário normal, não como root."
  exit 1
fi

echo "==> [1/8] Instalando pacotes necessários no Arch Linux..."
sudo pacman -S --needed --noconfirm chromium bubblewrap tinyproxy lua curl python jq

echo "==> [2/8] Preparando diretórios de isolamento e políticas..."
mkdir -p \
  "$HOME/.local/bin" \
  "$HOME/.config/systemd/user" \
  "$HOME/.config/chromium-agent" \
  "$HOME/Downloads/agent-sandbox"

sudo mkdir -p /etc/chromium/policies/managed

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
EOF

cat << 'EOF' > "$HOME/.config/chromium-agent-policy.json"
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
PORT="9222"

RUNTIME_DIR="/run/user/$(id -u)"
WAYLAND_NAME="${WAYLAND_DISPLAY:-wayland-1}"
WAYLAND_SOCKET="${XDG_RUNTIME_DIR:-$RUNTIME_DIR}/$WAYLAND_NAME"

stop_agent() {
  pkill -f "$PROFILE_DIR" 2>/dev/null || true
  for _ in {1..30}; do
    pgrep -f "$PROFILE_DIR" >/dev/null 2>&1 || break
    sleep 0.1
  done
}

start_agent() {
  mkdir -p "$PROFILE_DIR" "$SANDBOX_DOWNLOADS"

  local mode_flag=()
  if [[ "${1:-}" == "headless" ]]; then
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

case "${1:-}" in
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
    start_agent "${2:-}"
    echo "Chromium Worker isolado limpo e reiniciado na porta $PORT."
    command -v notify-send >/dev/null 2>&1 && \
      notify-send -a "Chromium-Agent" "Sandbox reiniciada" "Sessão limpa ativa na porta $PORT."
    ;;
  *)
    echo "Iniciando Chromium Worker isolado com interface na porta $PORT..."
    start_agent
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
EOF

chmod +x \
  "$HOME/.local/bin/agent-browser" \
  "$HOME/.local/bin/agent-allow" \
  "$HOME/.local/bin/claude-web"

echo "==> [7/8] Registrando Playwright MCP no Claude Code (se instalado)..."
if command -v claude >/dev/null 2>&1; then
  claude mcp remove playwright --scope user >/dev/null 2>&1 || true
  claude mcp add --transport stdio --scope user playwright -- \
    npx -y @playwright/mcp@latest --cdp-endpoint [http://127.0.0.1:9222](http://127.0.0.1:9222)
else
  echo "Aviso: CLI 'claude' não encontrada no PATH; pulei o registro automático do MCP."
fi

echo "==> [8/8] Configurando regras e atalhos Lua no Hyprland..."
if [[ -d "$HOME/.config/hypr" ]]; then
  cat << 'EOF' > "$HOME/.config/hypr/chromium-agent.lua"
local home = os.getenv("HOME")

local cmds = {
  "keyword windowrulev2 workspace 9 silent, class:^(Chromium-Agent)$",
  "keyword windowrulev2 noinitialfocus, class:^(Chromium-Agent)$",
  "keyword binds:workspace_back_and_forth true",
  "keyword bind SUPER, A, workspace, 9",
  "keyword bind SUPER SHIFT, A, exec, " .. home .. "/.local/bin/agent-browser reset",
}

os.execute("hyprctl --batch '" .. table.concat(cmds, " ; ") .. "'")
EOF

  HYPR_CONF="$HOME/.config/hypr/hyprland.conf"
  if [[ -f "$HYPR_CONF" ]]; then
    grep -qxF 'exec = lua ~/.config/hypr/chromium-agent.lua' "$HYPR_CONF" || \
      printf '\n# Chromium-Agent (Workspace 9 + Atalhos Lua)\nexec = lua ~/.config/hypr/chromium-agent.lua\n' >> "$HYPR_CONF"
  fi

  if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
fi

echo ""
echo "=========================================================="
echo " Instalação Linux concluída com sucesso!"
echo "=========================================================="
echo "1. Recarregue o shell:  source ~/.bashrc (ou ~/.zshrc)"
echo "2. Teste o proxy:       systemctl --user status tinyproxy-agent.service"
echo "3. Inicie o agente:     claude-web"
echo "4. Atalhos Hyprland:    SUPER + A (workspace 9) | SUPER + SHIFT + A (reset)"
```

---

## 🪟 2. Windows — Windows 10 / 11 (`setup-chromium-agent.ps1`)

### Execução Rápida

Salve o bloco abaixo como `setup-chromium-agent.ps1` e execute no **PowerShell**:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup-chromium-agent.ps1
```

### Código Completo (`setup-chromium-agent.ps1`)

```powershell
$ErrorActionPreference = "Stop"

Write-Host "==> [1/6] Verificando e instalando Zen Browser e Chromium via Winget..." -ForegroundColor Cyan
if (Get-Command winget -ErrorAction SilentlyContinue) {
    winget install --id Zen-Team.Zen-Browser -e --silent --accept-package-agreements --accept-source-agreements
    winget install --id Hibbiki.Chromium -e --silent --accept-package-agreements --accept-source-agreements
} else {
    Write-Warning "Winget não encontrado. Certifique-se de que Zen Browser e Chromium estejam instalados."
}

Write-Host "==> [2/6] Criando diretórios de isolamento e configurando PATH do usuário..." -ForegroundColor Cyan
$AgentBin = "$env:USERPROFILE\.local\bin"
$ProfileDir = "$env:USERPROFILE\.config\chromium-agent"
$SandboxDownloads = "$env:USERPROFILE\Downloads\agent-sandbox"

New-Item -ItemType Directory -Force -Path $AgentBin, $ProfileDir, $SandboxDownloads | Out-Null

$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $UserPath) { $UserPath = "" }
if ($UserPath -notlike "*$AgentBin*") {
    $NewPath = if ($UserPath.EndsWith(";") -or $UserPath -eq "") { "$UserPath$AgentBin" } else { "$UserPath;$AgentBin" }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    $env:Path = "$env:Path;$AgentBin"
}

Write-Host "==> [3/6] Instalando gerenciador de políticas (agent-allow.ps1)..." -ForegroundColor Cyan
@'
param(
    [Parameter(Position=0)]
    [ValidateSet("add", "rm", "remove", "del", "list", "ls", "init")]
    [string]$Action = "list",

    [Parameter(Position=1)]
    [string]$Target = ""
)

$BaseKey = "HKCU:\Software\Policies\Chromium"
$BlockKey = "$BaseKey\URLBlocklist"
$AllowKey = "$BaseKey\URLAllowlist"
$PortsKey = "$BaseKey\ExplicitlyBlockedPorts"

function Normalize-AgentUrl([string]$Url) {
    $Url = $Url.Trim()
    if (-not $Url) { return "" }
    if ($Url -notmatch "^[a-zA-Z]+://") {
        if ($Url -match "^(localhost|127\.0\.0\.1)") {
            return "http://$Url"
        }
        return "https://$Url"
    }
    return $Url
}

function Get-AllowList {
    if (-not (Test-Path $AllowKey)) { return @() }
    $props = Get-ItemProperty -Path $AllowKey
    $items = @()
    foreach ($p in $props.PSObject.Properties) {
        if ($p.Name -match "^\d+$") {
            $items += $p.Value
        }
    }
    return $items
}

function Save-AllowList([string[]]$Items) {
    New-Item -Path $BaseKey -Force | Out-Null
    Set-ItemProperty -Path $BaseKey -Name "DeveloperToolsAvailability" -Type DWord -Value 1

    Remove-Item -Path $BlockKey -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -Path $BlockKey -Force | Out-Null
    Set-ItemProperty -Path $BlockKey -Name "1" -Type String -Value "*"

    Remove-Item -Path $PortsKey -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -Path $PortsKey -Force | Out-Null
    $BlockedPorts = @("22", "25", "3306", "5432", "6379", "8080", "11434", "27017")
    for ($i = 0; $i -lt $BlockedPorts.Count; $i++) {
        Set-ItemProperty -Path $PortsKey -Name "$($i + 1)" -Type String -Value $BlockedPorts[$i]
    }

    Remove-Item -Path $AllowKey -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -Path $AllowKey -Force | Out-Null
    for ($i = 0; $i -lt $Items.Count; $i++) {
        Set-ItemProperty -Path $AllowKey -Name "$($i + 1)" -Type String -Value $Items[$i]
    }
}

if ($Action -eq "init") {
    $Defaults = @(
        "[https://example.com](https://example.com)",
        "[https://docs.python.org](https://docs.python.org)",
        "[https://github.com](https://github.com)",
        "http://localhost:3000",
        "[http://127.0.0.1:3000](http://127.0.0.1:3000)"
    )
    Save-AllowList $Defaults
    Write-Host "Políticas default-deny do Chromium-Agent inicializadas com sucesso."
    exit 0
}

$Current = Get-AllowList

if ($Action -in @("list", "ls")) {
    if ($Current.Count -eq 0) {
        Write-Host "Nenhum domínio ou URL na allowlist."
    } else {
        Write-Host "URLs permitidas no Chromium-Agent:"
        $Current | ForEach-Object { Write-Host "  - $_" }
    }
    exit 0
}

if (-not $Target) {
    Write-Error "Informe um domínio ou URL."
    exit 1
}

$Normalized = Normalize-AgentUrl $Target

if ($Action -eq "add") {
    if ($Current -contains $Normalized) {
        Write-Host "Já está na lista: $Normalized"
    } else {
        $Updated = $Current + $Normalized
        Save-AllowList $Updated
        Write-Host "Adicionado: $Normalized"
    }
} elseif ($Action -in @("rm", "remove", "del")) {
    $Updated = @($Current | Where-Object { $_ -ne $Normalized -and $_ -ne $Target -and $_ -notmatch "://$([regex]::Escape($Target))(/|:|$)" })
    if ($Updated.Count -eq $Current.Count) {
        Write-Host "Não encontrado na lista: $Target"
    } else {
        Save-AllowList $Updated
        Write-Host "Removido: $Target"
    }
}
'@ | Set-Content -Path "$AgentBin\agent-allow.ps1" -Encoding UTF8

& powershell -NoProfile -ExecutionPolicy Bypass -File "$AgentBin\agent-allow.ps1" init

Write-Host "==> [4/6] Instalando launcher agent-browser.ps1 e wrapper claude-web.ps1..." -ForegroundColor Cyan
@'
param(
    [Parameter(Position=0)]
    [ValidateSet("start", "headless", "clean", "reset", "restart")]
    [string]$Command = "start",

    [Parameter(Position=1)]
    [string]$Mode = ""
)

$ProfileDir = "$env:USERPROFILE\.config\chromium-agent"
$DownloadsDir = "$env:USERPROFILE\Downloads\agent-sandbox"
$Port = "9222"

$ChromiumPaths = @(
    "$env:LOCALAPPDATA\Chromium\Application\chrome.exe",
    "$env:ProgramFiles\Chromium\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Chromium\Application\chrome.exe"
)
$ChromiumExe = $ChromiumPaths | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $ChromiumExe) {
    Write-Error "Executável do Chromium não encontrado. Instale via: winget install Hibbiki.Chromium"
    exit 1
}

function Stop-AgentBrowser {
    Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe'" |
        Where-Object { $_.CommandLine -like "*chromium-agent*" } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 400
}

function Start-AgentBrowser([bool]$IsHeadless) {
    New-Item -ItemType Directory -Force -Path $ProfileDir, $DownloadsDir | Out-Null

    $DefaultPrefDir = "$ProfileDir\Default"
    $PrefFile = "$DefaultPrefDir\Preferences"
    if (-not (Test-Path $PrefFile)) {
        New-Item -ItemType Directory -Force -Path $DefaultPrefDir | Out-Null
        @{ download = @{ default_directory = $DownloadsDir } } |
            ConvertTo-Json -Depth 4 |
            Set-Content -Path $PrefFile -Encoding UTF8
    }

    $ArgsList = @(
        "--user-data-dir=`"$ProfileDir`"",
        "--remote-debugging-port=$Port",
        "--remote-debugging-address=127.0.0.1",
        "--no-first-run",
        "--no-default-browser-check",
        "--disable-sync",
        "--disable-background-timer-throttling",
        "--disable-backgrounding-occluded-windows",
        "--disable-renderer-backgrounding"
    )

    if ($IsHeadless) {
        $ArgsList += "--headless=new"
    }

    Start-Process -FilePath $ChromiumExe -ArgumentList $ArgsList | Out-Null
}

switch ($Command) {
    "headless" {
        Write-Host "Iniciando Chromium Worker (headless) na porta $Port..."
        Start-AgentBrowser $true
    }
    "clean" {
        Stop-AgentBrowser
        Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "Perfil do Chromium Worker encerrado e limpo."
    }
    { $_ -in @("reset", "restart") } {
        Stop-AgentBrowser
        Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
        Start-AgentBrowser ($Mode -eq "headless")
        Write-Host "Chromium Worker limpo e reiniciado na porta $Port."
    }
    default {
        Write-Host "Iniciando Chromium Worker com interface na porta $Port..."
        Start-AgentBrowser $false
    }
}
'@ | Set-Content -Path "$AgentBin\agent-browser.ps1" -Encoding UTF8

@'
$Port = "9222"
$CdpUrl = "[http://127.0.0.1](http://127.0.0.1):$Port/json/version"
$Headless = $false
$ClaudeArgs = @()

foreach ($arg in $args) {
    if ($arg -eq "--headless") {
        $Headless = $true
    } else {
        $ClaudeArgs += $arg
    }
}

$IsRunning = $false
try {
    $null = Invoke-RestMethod -Uri $CdpUrl -TimeoutSec 1 -ErrorAction Stop
    $IsRunning = $true
} catch {
    $IsRunning = $false
}

if (-not $IsRunning) {
    if ($Headless) {
        & "$env:USERPROFILE\.local\bin\agent-browser.ps1" headless
    } else {
        & "$env:USERPROFILE\.local\bin\agent-browser.ps1" start
    }

    for ($i = 0; $i -lt 25; $i++) {
        try {
            $null = Invoke-RestMethod -Uri $CdpUrl -TimeoutSec 1 -ErrorAction Stop
            break
        } catch {
            Start-Sleep -Milliseconds 200
        }
    }
}

& claude @ClaudeArgs
'@ | Set-Content -Path "$AgentBin\claude-web.ps1" -Encoding UTF8

Write-Host "==> [5/6] Criando wrappers .cmd globais para Terminal / CMD / PowerShell..." -ForegroundColor Cyan
'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\agent-browser.ps1" %*' |
  Set-Content -Path "$AgentBin\agent-browser.cmd" -Encoding ASCII

'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\agent-allow.ps1" %*' |
  Set-Content -Path "$AgentBin\agent-allow.cmd" -Encoding ASCII

'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\claude-web.ps1" %*' |
  Set-Content -Path "$AgentBin\claude-web.cmd" -Encoding ASCII

Write-Host "==> [6/6] Registrando Playwright MCP no Claude Code (se instalado)..." -ForegroundColor Cyan
if (Get-Command claude -ErrorAction SilentlyContinue) {
    try { claude mcp remove playwright --scope user 2>$null } catch {}
    claude mcp add --transport stdio --scope user playwright -- `
        npx -y @playwright/mcp@latest --cdp-endpoint [http://127.0.0.1:9222](http://127.0.0.1:9222)
} else {
    Write-Warning "CLI 'claude' não encontrada no PATH; pulei o registro automático do MCP."
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host " Instalação Windows concluída com sucesso!" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "1. Reabra seu terminal para carregar o PATH atualizado."
Write-Host "2. Defina o Zen Browser como navegador padrão nas Configurações do Windows."
Write-Host "3. Inicie o agente com: claude-web"
```

---

## 🧪 3. Validação Pós-Instalação (Linux & Windows)

Após executar o bootstrap do seu sistema operacional, valide o ambiente em 3 comandos:

```bash
# 1. Sobe uma sessão limpa do Chromium-Agent
agent-browser reset

# 2. Confirma se a API CDP responde na porta 9222
curl -s [http://127.0.0.1:9222/json/version](http://127.0.0.1:9222/json/version)

# 3. Confirma os domínios autorizados na allowlist
agent-allow list
```
