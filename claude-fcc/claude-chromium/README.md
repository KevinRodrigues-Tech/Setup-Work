# 🧠 Isolated AI Browser Architecture — Linux & Windows

Arquitetura de trabalho e segurança projetada para separar **navegação pessoal** de **execução autônoma de agentes de IA** (Claude Code, OpenBot, Open Interpreter e OpenDevin/OpenHands).

O objetivo deste setup é permitir que agentes naveguem, testem aplicações locais e executem tarefas na web em velocidade máxima sem ter acesso a contas pessoais, senhas, chaves SSH ou arquivos privados do sistema — e sem interferir na navegação diária.

---

## 🏗️ 1. Visão Geral da Arquitetura e Fluxo Diário

A separação funciona em **quatro camadas independentes**:

1. **Navegador Pessoal (`Zen Browser`):** Baseado em Gecko (Firefox), configurado como navegador padrão do sistema. Concentra e-mails, bancos, gerenciador de senhas e sessões autenticadas. Não expõe portas de depuração.
2. **Browser Worker de IA (`Chromium-Agent`):** Instância dedicada do Chromium iniciada com perfil isolado e **Chrome DevTools Protocol (CDP)** ativo exclusivamente em loopback (`127.0.0.1:9222`).
3. **Isolamento de Arquivos (Filesystem Sandbox):**
   * **Linux:** Executado dentro do **Bubblewrap (`bwrap`)**, mascarando todo o `$HOME` e `/etc` em RAM (`tmpfs`), expondo apenas a pasta de perfil do agente (`~/.config/chromium-agent`), o diretório exclusivo de downloads (`~/Downloads/agent-sandbox`) e as políticas de rede em modo somente leitura.
   * **Windows:** Executado com `--user-data-dir` segregado, pasta de downloads dedicada e suporte opcional ao **Windows Sandbox (`.wsb`)** para tarefas não confiáveis.
4. **Controle de Rede (*Default-Deny*):**
   * Políticas nativas do Chromium (`URLBlocklist: ["*"]`) bloqueiam qualquer site por padrão, liberando apenas domínios e portas locais cadastrados na `URLAllowlist`, além de bloquear portas sensíveis (`22`, `25`, `3306`, `5432`, `6379`, `8080`, `11434`, `27017`).
   * **Linux:** Camada extra de filtragem em nível de socket via **Tinyproxy** (`127.0.0.1:8888`) gerenciado por `systemd --user`.

### 🔄 Como funciona o fluxo no dia a dia

1. **Início da sessão:** Você abre seu terminal e executa `claude-web` (ou `claude-web --headless`). O wrapper verifica se a porta `127.0.0.1:9222` está ativa; se não estiver, sobe o `Chromium-Agent` desacoplado em segundo plano e conecta o Claude Code via Playwright MCP.
2. **Trabalho sem interrupção:** No Linux (Hyprland), a janela abre silenciosamente no **Workspace 9** sem roubar o foco do terminal. No Windows, permanece em uma **Área de Trabalho Virtual** separada. Com as flags anti-throttling ativas, o navegador mantém performance total mesmo oculto.
3. **Liberação sob demanda:** Precisa que o agente acesse uma documentação ou servidor local novo? Basta rodar `agent-allow add docs.astro.build` ou `agent-allow add localhost:4321` no terminal.
4. **Inspeção rápida:** Pressione `SUPER + \` (Linux) ou `Win + Ctrl + Seta` (Windows) para visualizar o que o agente está fazendo em tempo real e pressione o mesmo atalho novamente para retornar ao terminal.
5. **Limpeza instantânea:** Ao terminar uma tarefa ou trocar de contexto, execute `agent-browser reset` (ou `SUPER + SHIFT + \` no Linux) para encerrar o processo, apagar cookies/sessões e subir uma instância limpa.

---

## 🐧 2. Guia Completo — Linux (Arch Linux + Hyprland)

### Passo 2.1: Instalar dependências

```bash
sudo pacman -S --needed chromium bubblewrap tinyproxy lua curl python jq
```

### Passo 2.2: Travar o Zen Browser como navegador padrão

Garante que links clicados em aplicativos ou abertos por CLIs (como `gh` ou fluxos OAuth) nunca abram na janela dos agentes:

```bash
ls /usr/share/applications/ | grep -i zen

xdg-settings set default-web-browser zen.desktop
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
echo 'export BROWSER="zen-browser"' >> ~/.bashrc
source ~/.bashrc
```

### Passo 2.3: Configurar flags do Chromium (`~/.config/chromium-flags.conf`)

Ativa IME no Wayland, bloqueia popups de chaveiro do sistema e impede que o Chromium reduza a velocidade de abas ocultas em outro workspace:

```bash
cat << 'EOF' > ~/.config/chromium-flags.conf
--enable-wayland-ime
--no-first-run
--no-default-browser-check
--disable-sync
--password-store=basic
--disable-background-timer-throttling
--disable-backgrounding-occluded-windows
--disable-renderer-backgrounding
EOF
```

### Passo 2.4: Criar políticas de rede (`~/.config/chromium-agent-policy.json`)

Define a política *default-deny* que será montada virtualmente dentro do `/etc/chromium/policies/managed/agent-policy.json` da sandbox:

```bash
cat << 'EOF' > ~/.config/chromium-agent-policy.json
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
```

### Passo 2.5: Configurar o Tinyproxy e o serviço Systemd de usuário

Adiciona uma segunda camada de bloqueio em nível de socket HTTP/HTTPS (portas `80` e `443` apenas para domínios autorizados):

```bash
cat << 'EOF' > ~/.config/tinyproxy-allowlist
^example\.com$
^github\.com$
^docs\.python\.org$
EOF

cat << EOF > ~/.config/tinyproxy-agent.conf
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

mkdir -p ~/.config/systemd/user

cat << 'EOF' > ~/.config/systemd/user/tinyproxy-agent.service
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

systemctl --user daemon-reload
systemctl --user enable --now tinyproxy-agent.service
```

### Passo 2.6: Criar os comandos `agent-browser`, `agent-allow` e `claude-web`

```bash
mkdir -p ~/.local/bin ~/Downloads/agent-sandbox

# 1. Launcher isolado com Bubblewrap + SwiftShader + CDP 9222
cat << 'EOF' > ~/.local/bin/agent-browser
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
        --proxy-server="[http://127.0.0.1:8888](http://127.0.0.1:8888)"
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
    if curl -sf "[http://127.0.0.1](http://127.0.0.1):$PORT/json/version" >/dev/null 2>&1; then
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

# 2. Gerenciador CLI da allowlist (sincroniza Policy JSON + Tinyproxy)
cat << 'EOF' > ~/.local/bin/agent-allow
#!/usr/bin/env bash

POLICY_FILE="$HOME/.config/chromium-agent-policy.json"
TINYPROXY_FILE="$HOME/.config/tinyproxy-allowlist"

if [[ $# -lt 1 ]]; then
  echo "Uso: agent-allow {add|rm|list} [dominio_ou_url]"
  exit 1
fi

python3 - "$1" "${2:-}" "$POLICY_FILE" "$TINYPROXY_FILE" << 'PY'
import json, os, re, sys
from urllib.parse import urlparse

action, raw_target, policy_path, tinyproxy_path = sys.argv[1:5]

default_policy = {
    "URLBlocklist": ["*"],
    "URLAllowlist": [],
    "ExplicitlyBlockedPorts": ["22", "25", "3306", "5432", "6379", "8080", "11434", "27017"],
    "DeveloperToolsAvailability": 1,
}

data = json.load(open(policy_path, encoding="utf-8")) if os.path.exists(policy_path) else default_policy
allowlist = data.setdefault("URLAllowlist", [])

def normalize_url(target: str) -> str:
    target = target.strip()
    if not target:
        return ""
    if "://" not in target:
        return f"http://{target}" if target.startswith(("localhost", "127.0.0.1")) else f"https://{target}"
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
    print("URLs permitidas no Chromium-Agent:" if allowlist else "Nenhum domínio na allowlist.")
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
        print(f"Não encontrado: {raw_target}")
    else:
        with open(policy_path, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
            f.write("\n")
        sync_tinyproxy(allowlist)
        print(f"Removido: {raw_target}")
else:
    print(f"Ação inválida: {action}", file=sys.stderr)
    sys.exit(1)
PY

if [[ "$1" == "add" || "$1" == "rm" || "$1" == "remove" || "$1" == "del" ]]; then
  if systemctl --user is-active --quiet tinyproxy-agent.service; then
    systemctl --user restart tinyproxy-agent.service
  fi
fi
EOF

# 3. Wrapper Claude Code
cat << 'EOF' > ~/.local/bin/claude-web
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

chmod +x ~/.local/bin/agent-browser ~/.local/bin/agent-allow ~/.local/bin/claude-web
```

### Passo 2.7: Regras e atalhos Lua no Hyprland (`~/.config/hypr/chromium-agent.lua`)

Envia o `Chromium-Agent` automaticamente para o **workspace 9** sem roubar foco e cria os atalhos `SUPER + \` (alternar ida/volta) e `SUPER + SHIFT + \` (reset limpo):

```bash
cat << 'EOF' > ~/.config/hypr/chromium-agent.lua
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

echo 'dofile(os.getenv("HOME") .. "/.config/hypr/chromium-agent.lua")' >> ~/.config/hypr/hyprland.lua
```

---

## 🪟 3. Guia Completo — Windows (10 / 11)

No Windows, replicamos a mesma separação utilizando o **Zen Browser** como navegador padrão, o **Chromium** com diretório de perfil isolado na porta `127.0.0.1:9222` e **Políticas de Registro do Usuário (`HKCU\Software\Policies\Chromium`)** — que aplicam bloqueio *default-deny* sem exigir privilégios de Administrador a cada alteração e sem interferir no Zen Browser.

### Passo 3.1: Instalar Zen Browser e Chromium via Winget

```powershell
winget install --id Zen-Team.Zen-Browser -e
winget install --id Hibbiki.Chromium -e
```
*(Após instalar, abra o Zen Browser uma vez e defina-o como navegador padrão em **Configurações do Windows → Aplicativos → Aplicativos padrão**).*

### Passo 3.2: Criar diretório de scripts e pastas isoladas

```powershell
$AgentBin = "$env:USERPROFILE\.local\bin"
$ProfileDir = "$env:USERPROFILE\.config\chromium-agent"
$SandboxDownloads = "$env:USERPROFILE\Downloads\agent-sandbox"

New-Item -ItemType Directory -Force -Path $AgentBin, $ProfileDir, $SandboxDownloads | Out-Null

$CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($CurrentPath -notlike "*$AgentBin*") {
    [Environment]::SetEnvironmentVariable("Path", "$CurrentPath;$AgentBin", "User")
}
```

### Passo 3.3: Criar o gerenciador de políticas (`agent-allow.ps1`)

```powershell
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
'@ | Set-Content -Path "$env:USERPROFILE\.local\bin\agent-allow.ps1" -Encoding UTF8

powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.local\bin\agent-allow.ps1" init
```

### Passo 3.4: Criar `agent-browser.ps1`, `claude-web.ps1` e wrappers `.cmd`

```powershell
# 1. Launcher do Chromium-Agent isolado na porta 9222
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
'@ | Set-Content -Path "$env:USERPROFILE\.local\bin\agent-browser.ps1" -Encoding UTF8

# 2. Wrapper claude-web.ps1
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
'@ | Set-Content -Path "$env:USERPROFILE\.local\bin\claude-web.ps1" -Encoding UTF8

# 3. Wrappers .cmd para chamada direta
'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\agent-browser.ps1" %*' |
  Set-Content -Path "$env:USERPROFILE\.local\bin\agent-browser.cmd" -Encoding ASCII

'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\agent-allow.ps1" %*' |
  Set-Content -Path "$env:USERPROFILE\.local\bin\agent-allow.cmd" -Encoding ASCII

'@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.local\bin\claude-web.ps1" %*' |
  Set-Content -Path "$env:USERPROFILE\.local\bin\claude-web.cmd" -Encoding ASCII
```

---

## 🤖 4. Conectando os Agentes de IA (Linux & Windows)

### Claude Code (Playwright MCP)

```bash
claude mcp add --transport stdio --scope user playwright -- \
  npx -y @playwright/mcp@latest --cdp-endpoint [http://127.0.0.1:9222](http://127.0.0.1:9222)
```

Ou declare diretamente em `~/.claude.json` (Linux) / `%USERPROFILE%\.claude.json` (Windows):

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

---

## ⚡ 5. Cheat Sheet: Comandos e Atalhos Diários

| Ação | Comando / Atalho (Linux) | Comando / Atalho (Windows) |
| :--- | :--- | :--- |
| **Iniciar Claude Code + Browser Worker** | `claude-web` | `claude-web` |
| **Iniciar em modo invisível (Headless)** | `claude-web --headless` | `claude-web --headless` |
| **Subir apenas o Chromium-Agent** | `agent-browser` (ou `agent-browser x11`) | `agent-browser` |
| **Resetar perfil/cookies e reiniciar** | `agent-browser reset` ou `SUPER + SHIFT + \` | `agent-browser reset` |
| **Encerrar e limpar perfil** | `agent-browser clean` | `agent-browser clean` |
| **Liberar novo site ou porta local** | `agent-allow add docs.astro.build` | `agent-allow add docs.astro.build` |
| **Remover site da allowlist** | `agent-allow rm docs.astro.build` | `agent-allow rm docs.astro.build` |
| **Listar sites permitidos** | `agent-allow list` | `agent-allow list` |
| **Alternar ida/volta para tela do agente** | `SUPER + \` (Workspace 9) | `Win + Ctrl + Seta Esquerda/Direita` |

---

## 📦 6. Gerenciamento via Dotfiles (Chezmoi & GNU Stow)

### Opção A: Chezmoi (Multiplataforma — Linux & Windows)

```text
dotfiles/
├── .chezmoiignore
├── dot_config/
│   ├── chromium-flags.conf
│   ├── chromium-agent-policy.json
│   ├── tinyproxy-allowlist
│   ├── tinyproxy-agent.conf.tmpl
│   ├── hypr/
│   │   └── chromium-agent.lua.tmpl
│   └── systemd/
│       └── user/
│           └── tinyproxy-agent.service
├── dot_local/
│   └── bin/
│       ├── executable_agent-browser
│       ├── executable_agent-allow
│       ├── executable_claude-web
│       ├── agent-browser.ps1
│       ├── agent-allow.ps1
│       ├── claude-web.ps1
│       ├── agent-browser.cmd
│       ├── agent-allow.cmd
│       └── claude-web.cmd
├── run_onchange_after_linux-setup.sh.tmpl
└── run_onchange_after_windows-setup.ps1.tmpl
```

```bash
chezmoi apply -v
```

### Opção B: GNU Stow (Linux via Symlinks)

```bash
chmod +x scripts/post-stow-linux.sh
./scripts/post-stow-linux.sh
```
