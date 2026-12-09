# 🧠 Isolated AI Browser Architecture — Linux & Windows

Arquitetura de trabalho e segurança projetada para separar **navegação pessoal** de **execução autônoma de agentes de IA** (Claude Code, OpenBot, Open Interpreter e OpenDevin/OpenHands).

O objetivo deste setup é permitir que agentes naveguem, testem aplicações locais e executem tarefas na web em velocidade máxima sem ter acesso a contas pessoais, senhas, chaves SSH ou arquivos privados do sistema — e sem interferir na navegação diária.

---

## 🏗️ 1. Visão Geral da Arquitetura e Fluxo Diário

A separação funciona em **quatro camadas independentes**:

1. **Navegador Pessoal (`Zen Browser`):** Baseado em Gecko (Firefox), configurado como navegador padrão do sistema. Concentra e-mails, bancos, gerenciador de senhas e sessões autenticadas. Não expõe portas de depuração.
2. **Browser Worker de IA (`Chromium-Agent`):** Instância dedicada do Chromium iniciada com perfil isolado e **Chrome DevTools Protocol (CDP)** ativo exclusivamente em loopback (`127.0.0.1:9222`).
3. **Isolamento de Arquivos (Filesystem Sandbox):**
   * **Linux:** Executado dentro do **Bubblewrap (`bwrap`)**, mascarando todo o `$HOME` real em RAM (`tmpfs`) e expondo apenas a pasta de perfil do agente e um diretório exclusivo de downloads (`~/Downloads/agent-sandbox`).
   * **Windows:** Executado com `--user-data-dir` segregado, pasta de downloads dedicada e suporte opcional ao **Windows Sandbox (`.wsb`)** para tarefas não confiáveis.
4. **Controle de Rede (*Default-Deny*):**
   * Políticas nativas do Chromium (`URLBlocklist: ["*"]`) bloqueiam qualquer site por padrão, liberando apenas domínios e portas locais cadastrados na `URLAllowlist`, além de bloquear portas sensíveis (`22`, `3306`, `5432`, `6379`, `11434`, `27017`).
   * **Linux:** Camada extra de filtragem em nível de socket via **Tinyproxy** (`127.0.0.1:8888`) gerenciado por `systemd --user`.

### 🔄 Como funciona o fluxo no dia a dia

1. **Início da sessão:** Você abre seu terminal e executa `claude-web` (ou `claude-web --headless`). O wrapper verifica se a porta `127.0.0.1:9222` está ativa; se não estiver, sobe o `Chromium-Agent` em segundo plano e conecta o Claude Code via Playwright MCP.
2. **Trabalho sem interrupção:** No Linux (Hyprland), a janela abre silenciosamente no **Workspace 9** sem roubar o foco do terminal. No Windows, permanece em uma **Área de Trabalho Virtual** separada. Com as flags anti-throttling ativas, o navegador mantém performance total mesmo oculto.
3. **Liberação sob demanda:** Precisa que o agente acesse uma documentação ou servidor local novo? Basta rodar `agent-allow add docs.astro.build` ou `agent-allow add localhost:4321` no terminal.
4. **Inspeção rápida:** Pressione `SUPER + A` (Linux) ou `Win + Ctrl + Seta` (Windows) para visualizar o que o agente está clicando em tempo real e volte imediatamente para o terminal.
5. **Limpeza instantânea:** Ao terminar uma tarefa ou trocar de contexto, execute `agent-browser reset` (ou `SUPER + SHIFT + A` no Linux) para encerrar o processo, apagar cookies/sessões e subir uma instância limpa.

---

## 🐧 2. Guia Completo — Linux (Arch Linux + Hyprland)

### Passo 2.1: Instalar dependências

```bash
sudo pacman -S --needed chromium bubblewrap tinyproxy lua curl python jq
```

### Passo 2.2: Travar o Zen Browser como navegador padrão

Garante que links clicados em aplicativos ou abertos por CLIs (como `gh` ou fluxos OAuth) nunca abram na janela dos agentes:

```bash
# Verifique o nome exato do .desktop instalado (ex: zen.desktop ou zen-browser.desktop)
ls /usr/share/applications/ | grep -i zen

# Defina como padrão do sistema e do shell
xdg-settings set default-web-browser zen.desktop
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
echo 'export BROWSER="zen-browser"' >> ~/.bashrc
source ~/.bashrc
```
*(Caso utilize Zsh, substitua `~/.bashrc` por `~/.zshrc`).*

### Passo 2.3: Configurar flags do Chromium (`~/.config/chromium-flags.conf`)

Ativa **Wayland nativo**, **aceleração por GPU**, bloqueia popups de chaveiro do sistema e impede que o Chromium reduza a velocidade de abas ocultas em outro workspace:

```bash
cat << 'EOF' > ~/.config/chromium-flags.conf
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
```

### Passo 2.4: Criar políticas de rede e diretório de montagem

Cria o ponto de montagem vazio no host (para não afetar outras instâncias) e a política *default-deny* que será injetada dentro do Bubblewrap:

```bash
sudo mkdir -p /etc/chromium/policies/managed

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

# 1. Launcher isolado com Bubblewrap
cat << 'EOF' > ~/.local/bin/agent-browser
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

Envia o `Chromium-Agent` automaticamente para o **workspace 9** sem roubar foco e cria os atalhos `SUPER + A` (alternar ida/volta) e `SUPER + SHIFT + A` (reset limpo):

```bash
cat << 'EOF' > ~/.config/hypr/chromium-agent.lua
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

echo 'exec = lua ~/.config/hypr/chromium-agent.lua' >> ~/.config/hypr/hyprland.conf
hyprctl reload
```

---

## 🪟 3. Guia Completo — Windows (10 / 11)

No Windows, replicamos a mesma separação utilizando o **Zen Browser** como navegador padrão, o **Chromium** com diretório de perfil isolado na porta `127.0.0.1:9222` e **Políticas de Registro do Usuário (`HKCU\Software\Policies\Chromium`)** — que aplicam bloqueio *default-deny* sem exigir privilégios de Administrador a cada alteração e sem interferir no Zen Browser.

### Passo 3.1: Instalar Zen Browser e Chromium via Winget

Abra o **PowerShell** e instale ambos os navegadores:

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

# Adiciona ~/.local/bin ao PATH permanente do usuário
$CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($CurrentPath -notlike "*$AgentBin*") {
    [Environment]::SetEnvironmentVariable("Path", "$CurrentPath;$AgentBin", "User")
}
```

### Passo 3.3: Criar o gerenciador de políticas (`agent-allow.ps1`)

Este script grava as regras `URLBlocklist`, `URLAllowlist` e `ExplicitlyBlockedPorts` diretamente no Registro do Chromium para o usuário atual (`HKCU`):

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

# Inicializa as políticas padrão no Registro
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.local\bin\agent-allow.ps1" init
```

### Passo 3.4: Criar o launcher `agent-browser.ps1` e o wrapper `claude-web.ps1`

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

    # Configura pasta de downloads isolada nas preferências do perfil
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
```

### Passo 3.5: Criar wrappers `.cmd` para chamar direto no Terminal / CMD / PowerShell

Permite digitar `claude-web`, `agent-browser` e `agent-allow` diretamente sem precisar escrever `.ps1`:

```powershell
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

### Passo 3.6: Isolamento de Workspace no Windows

* **Áreas de Trabalho Virtuais (Nativo):** Pressione `Win + Ctrl + D` para criar uma segunda Área de Trabalho dedicada ao `Chromium-Agent` e alterne instantaneamente entre seu terminal e o navegador usando `Win + Ctrl + Seta Esquerda/Direita`.
* **Windows Sandbox (Opcional — Isolamento Máximo):** Para executar agentes em páginas desconhecidas sem expor o sistema host, habilite o recurso **Área Restrita do Windows** (`Enable-WindowsOptionalFeature -FeatureName "Containers-DisposableClientVM" -All -Online`) e rode o Chromium dentro de uma VM descartável que apaga tudo ao fechar.

---

## 🤖 4. Conectando os Agentes de IA (Linux & Windows)

### Claude Code (Playwright MCP)

Registre o servidor MCP global do Playwright apontando para o endpoint CDP ativo em `127.0.0.1:9222`:

```bash
claude mcp add --transport stdio --scope user playwright -- \
  npx -y @playwright/mcp@latest --cdp-endpoint [http://127.0.0.1:9222](http://127.0.0.1:9222)
```

Ou declare diretamente no arquivo `~/.claude.json` (Linux) / `%USERPROFILE%\.claude.json` (Windows):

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

### Outros Agentes (OpenBot, Open Interpreter, OpenDevin / OpenHands)

* **Execução nativa no host (Linux/Windows):** Aponte o cliente CDP ou biblioteca de automação para `http://127.0.0.1:9222`.
* **Execução dentro de container Docker (ex.: OpenDevin / OpenHands):** Adicione `--add-host=host.docker.internal:host-gateway` ao rodar o container e configure o endpoint do navegador como `http://host.docker.internal:9222`.

---

## ⚡ 5. Cheat Sheet: Comandos e Atalhos Diários

| Ação | Comando / Atalho (Linux) | Comando / Atalho (Windows) |
| :--- | :--- | :--- |
| **Iniciar Claude Code + Browser Worker** | `claude-web` | `claude-web` |
| **Iniciar em modo invisível (Headless)** | `claude-web --headless` | `claude-web --headless` |
| **Subir apenas o Chromium-Agent** | `agent-browser` | `agent-browser` |
| **Resetar perfil/cookies e reiniciar** | `agent-browser reset` ou `SUPER + SHIFT + A` | `agent-browser reset` |
| **Encerrar e limpar perfil** | `agent-browser clean` | `agent-browser clean` |
| **Liberar novo site ou porta local** | `agent-allow add docs.astro.build` | `agent-allow add docs.astro.build` |
| **Remover site da allowlist** | `agent-allow rm docs.astro.build` | `agent-allow rm docs.astro.build` |
| **Listar sites permitidos** | `agent-allow list` | `agent-allow list` |
| **Alternar para tela do agente** | `SUPER + A` (Workspace 9) | `Win + Ctrl + Seta Esquerda/Direita` |

---

## 🔍 6. Checklist de Auditoria e Validação

- [ ] **Endpoint CDP ativo:** `curl -s http://127.0.0.1:9222/json/version` retorna o JSON com `"Browser"` e `"webSocketDebuggerUrl"`.
- [ ] **Política Default-Deny aplicada:** Acessar `chrome://policy` no `Chromium-Agent` exibe `URLBlocklist` (`*`), `URLAllowlist` e `ExplicitlyBlockedPorts` com status `OK`.
- [ ] **Bloqueio de sites não autorizados:** Tentar navegar para `https://google.com` dentro do `Chromium-Agent` retorna `ERR_BLOCKED_BY_ADMINISTRATOR` (ou `403 Filtered` via Tinyproxy no Linux).
- [ ] **Isolamento de arquivos (Linux):** Abrir `file:///home/` dentro do `Chromium-Agent` exibe apenas `.config` (perfil/flags) e `Downloads` (`~/Downloads/agent-sandbox`), ocultando `.ssh`, `.gnupg` e o perfil do Zen Browser.
- [ ] **Navegador padrão preservado:** Clicar em qualquer link externo no terminal ou em outros apps abre exclusivamente no **Zen Browser**.
