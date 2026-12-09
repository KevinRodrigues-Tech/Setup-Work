# 🖥️ Sunshine & Moonlight — Streaming de Tela e Acesso Remoto de Baixa Latência

> Arquitetura cliente-servidor para transmissão de desktop e aplicações aceleradas por GPU com latência mínima, permitindo usar um notebook como segundo monitor virtual ou acessar a estação principal remotamente pelo celular/tablet via Tailscale.

---

## 📋 Visão Geral e Arquitetura

* **Categoria:** Acesso Remoto / Streaming de Tela / Segundo Monitor Virtual
* **Sunshine (Host):** Servidor open-source que captura vídeo e áudio via hardware (NVENC, VAAPI/AMF ou Intel QuickSync) e injeta periféricos virtuais (teclado, mouse e gamepad) no sistema operacional.
* **Moonlight (Cliente):** Cliente multiplataforma (Arch Linux, Windows, Android e iOS) que decodifica o fluxo H.264, HEVC (H.265) ou AV1 em tempo real.
* **Modo Monitor Virtual (`HEADLESS`):** No Hyprland, permite criar uma tela virtual dedicada para estender a área de trabalho para um notebook secundário ou isolar a sessão remota sem precisar manter o monitor físico ligado.

```mermaid
flowchart LR
    subgraph Host["Host (Sunshine Server)"]
        Arch["🐧 Arch Linux + Hyprland\nMonitor Físico + HEADLESS-2\nNVENC / VAAPI + uinput"]
        Win["🪟 Windows Host\nServiço em Background\nCaptura UAC / Login"]
    end

    subgraph Rede["Transporte (LAN ou Tailscale 100.64.0.0/10)"]
        Stream["TCP 47984-48010\nUDP 47998-48010\n(HEVC / AV1 Low-Latency)"]
    end

    subgraph Clients["Clientes (Moonlight)"]
        Laptop["💻 Notebook (Segundo Monitor)"]
        Mobile["📱 Android / iOS (Acesso Remoto)"]
    end

    Arch --> Stream
    Win --> Stream
    Stream --> Laptop
    Stream --> Mobile
```

---

## ⚙️ Pré-requisitos e Portas de Rede

### Portas Utilizadas pelo Sunshine
| Protocolo | Portas | Finalidade |
| :--- | :--- | :--- |
| **TCP** | `47984`, `47989`, `48010` | Pareamento, controle de sessão e RTSP |
| **TCP** | `47990` | Painel Web de administração (`https://localhost:47990`) |
| **UDP** | `47998` – `48000`, `48002`, `48010` | Fluxo de vídeo, áudio e retorno de input (mouse/teclado) |

> **Nota sobre Firewall:** Ao utilizar o **Tailscale** para acesso externo, **não** abra essas portas no roteador (*Port Forwarding*). Libere o tráfego apenas na interface `tailscale0` (e na rede local confiável, se necessário).

---

## 🚀 Instalação e Configuração do Host (Sunshine)

### 🐧 Arch Linux (Hyprland / Wayland)

#### 1. Instalação do Pacote
Instale via AUR (`yay` ou `paru`) utilizando o binário pré-compilado ou compilação local:
```bash
yay -S --needed sunshine-bin
```

#### 2. Permissões de Input Virtual (`uinput`) e Captura (`KMS`)
No Wayland, o Sunshine precisa de acesso ao dispositivo `/dev/uinput` para mover o cursor e digitar remotamente, além de capacidade `cap_sys_admin` caso utilize captura direta via DRM/KMS:

```bash
# 1. Adicionar seu usuário ao grupo input
sudo usermod -aG input $USER

# 2. Criar regra udev para liberar /dev/uinput ao usuário da sessão
echo 'KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess"' | \
  sudo tee /etc/udev/rules.d/85-sunshine.rules

# 3. Recarregar regras udev e carregar o módulo uinput no boot
sudo udevadm control --reload-rules && sudo udevadm trigger
echo "uinput" | sudo tee /etc/modules-load.d/uinput.conf
sudo modprobe uinput

# 4. (Opcional) Permitir captura KMS em nível de kernel
sudo setcap cap_sys_admin+p $(readlink -f $(which sunshine))
```
> **Importante:** Faça logout e login novamente na sessão do Hyprland após adicionar seu usuário ao grupo `input`.

#### 3. Ativação do Serviço Systemd de Usuário
```bash
systemctl --user daemon-reload
systemctl --user enable --now sunshine
```

#### 4. Configuração de Monitor Virtual no Hyprland (`HEADLESS-2`)
Ideal para transformar um notebook em segundo monitor via rede local ou acessar o PC remotamente na resolução exata do cliente sem acender o monitor principal.

* **Módulo Lua no Hyprland (`~/.config/hypr/sunshine-display.lua`):**
  Carregue no `hyprland.conf` com `exec = lua ~/.config/hypr/sunshine-display.lua`.
  ```lua
  local cmds = {
    -- Cria a saída virtual caso ainda não exista
    "output create headless",
    -- Configura o monitor virtual à direita do monitor principal (ajuste resolução/posição conforme seu setup)
    "keyword monitor HEADLESS-2,1920x1080@60,auto-right,1",
  }

  os.execute("hyprctl --batch '" .. table.concat(cmds, " ; ") .. "'")
  ```

* **Ajuste Dinâmico Automático no Sunshine (Opcional):**
  No painel web do Sunshine (`https://localhost:47990` > **Applications**), você pode criar uma aplicação chamada **Desktop Virtual** e configurar comandos que adaptam a resolução do `HEADLESS-2` exatamente ao dispositivo que conectou:
  * **Do Command:**
    ```bash
    sh -c 'hyprctl keyword monitor "HEADLESS-2,${SUNSHINE_CLIENT_WIDTH}x${SUNSHINE_CLIENT_HEIGHT}@${SUNSHINE_CLIENT_FPS},auto-right,1"'
    ```
  * **Undo Command:**
    ```bash
    sh -c 'hyprctl keyword monitor "HEADLESS-2,1920x1080@60,auto-right,1"'
    ```

#### 5. Liberação no Firewall (UFW)
```bash
# Liberar apenas na rede Tailscale (recomendado)
sudo ufw allow in on tailscale0 to any port 47984,47989,48010 proto tcp
sudo ufw allow in on tailscale0 to any port 47998:48010 proto udp
sudo ufw reload
```

---

### 🪟 Windows (Host)

#### 1. Instalação via WinGet (PowerShell como Administrador)
```powershell
winget install -e --id LizardByte.Sunshine --accept-package-agreements --accept-source-agreements
```
> Durante a instalação, mantenha marcada a opção de instalar o **Sunshine como Serviço do Windows** — isso permite visualizar e controlar a tela de bloqueio do Windows e prompts de elevação (UAC) remotamente.

#### 2. Configuração de Monitor Virtual no Windows (Sem Monitor Físico)
Se o Windows estiver operando sem monitor conectado ou com a tampa fechada, instale um driver de monitor virtual (como o **Virtual Display Driver / IddSampleDriver**) para evitar que a GPU interrompa a renderização de quadros.

---

## 📱 Instalação e Pareamento dos Clientes (Moonlight)

### 1. Instalação por Plataforma

* **Arch Linux:**
  ```bash
  sudo pacman -S --needed moonlight-qt
  ```
* **Windows (PowerShell):**
  ```powershell
  winget install -e --id MoonlightGameStreamingProject.Moonlight --accept-package-agreements --accept-source-agreements
  ```
* **Android:** Instale **Moonlight Game Streaming** via **Google Play Store** ou **F-Droid**.
* **iOS (iPhone / iPad):** Instale **Moonlight Game Streaming** pela **App Store**.

---

### 2. Configuração Inicial do Painel Sunshine e Pareamento

1. No host, acesse **`https://localhost:47990`** no navegador (aceite o aviso de certificado autoassinado local).
2. Crie um **usuário e senha** administrativos para o painel web.
3. Em **Configuration > Audio/Video**:
   * **Display Device ID / Output Name:** Defina o identificador do monitor desejado (ex.: `HEADLESS-2` no Hyprland para streaming dedicado ou o nome da saída física em `hyprctl monitors`).
   * **Encoder:** Selecione `NVENC` (NVIDIA), `VAAPI` (AMD/Intel no Linux) ou `AMD AMF` / `Intel QuickSync` (Windows).
4. Abra o **Moonlight** no dispositivo cliente:
   * Na mesma rede Wi-Fi/LAN, o host aparecerá automaticamente.
   * Clique no ícone do host para gerar um **PIN de 4 dígitos**.
   * No navegador do host, abra a aba **PIN** (`https://localhost:47990/pin`), digite o código e clique em **Send**.

---

## 🌐 Integração com Tailscale (Acesso Remoto Externo)

A descoberta automática (mDNS) funciona apenas na rede local. Para conectar de qualquer lugar via **Tailscale**:

1. Certifique-se de que o **Tailscale** está conectado tanto no host quanto no cliente (notebook ou celular).
2. No **Moonlight**, clique no ícone **Adicionar PC manualmente** (`+` com monitor).
3. Insira o nome **MagicDNS** (ex.: `arch-desktop` ou `win-workstation`) ou o IP Tailscale (`100.x.y.z`) do host.
4. Conclua o pareamento via PIN normalmente.

### Ajustes Recomendados no Moonlight para Uso Produtivo / Remoto
* **Resolução e FPS:** `1920x1080` a `60 FPS` (economia de bateria e banda) ou resolução nativa do segundo monitor em LAN.
* **Bitrate de Vídeo:**
  * **LAN / Cabo / Wi-Fi 5GHz (Segundo Monitor):** `40 Mbps` – `80 Mbps`
  * **4G / 5G / Wi-Fi Externo (via Tailscale):** `10 Mbps` – `25 Mbps`
* **Codec de Vídeo:** `HEVC (H.265)` ou `AV1` (oferece nitidez muito superior para leitura de texto e código com menor consumo de banda).
* **Atalhos Úteis no Cliente Desktop (Linux / Windows):**
  * `Ctrl + Alt + Shift + Q` — Encerra a sessão de streaming imediatamente.
  * `Ctrl + Alt + Shift + Z` — Alterna a captura do cursor entre a janela remota e o sistema local.
  * `Ctrl + Alt + Shift + S` — Exibe estatísticas de latência, FPS e perda de pacotes na tela.

---

## ⚡ Cheat Sheet de Comandos (Arch Linux)

| Comando | O que faz |
| :--- | :--- |
| `systemctl --user status sunshine` | Verifica se o servidor Sunshine está ativo e sem erros de encoder. |
| `systemctl --user restart sunshine` | Reinicia o servidor após alterar monitor ou configurações. |
| `journalctl --user -u sunshine -f` | Acompanha os logs de conexão e captura em tempo real. |
| `hyprctl monitors` | Lista os nomes exatos dos monitores físicos e virtuais (`HEADLESS-*`). |
| `hyprctl output create headless` | Cria sob demanda uma nova saída de vídeo virtual no Hyprland. |
| `hyprctl output remove HEADLESS-2` | Remove a saída virtual quando não estiver mais em uso. |

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| Vídeo transmite normalmente, mas mouse e teclado não respondem | Falta de permissão em `/dev/uinput` ou sessão não reiniciada após `usermod` | Confirme que `/dev/uinput` existe (`ls -l /dev/uinput`), aplique a regra `udev` e refaça login no Hyprland |
| Tela preta ao conectar no Arch Linux (Wayland) | Método de captura incompatível ou `output_name` desatualizado | Verifique o nome exato do monitor em `hyprctl monitors`, atualize no painel Web do Sunshine e reinicie o serviço |
| Não é possível acessar `https://localhost:47990` | Serviço parado ou bloqueio na porta `47990` | Rode `systemctl --user start sunshine` e verifique `ss -tulpn \| grep 47990` |
| Texto borrado ao usar terminal ou IDE remotamente | Bitrate baixo ou codec H.264 com subamostragem | Altere o codec para **HEVC** ou **AV1** nas configurações do Moonlight e suba o bitrate acima de `20 Mbps` |
| Moonlight não encontra o PC fora de casa | Descoberta mDNS não atravessa túneis VPN | Adicione o host manualmente no Moonlight usando o IP `100.x.y.z` ou nome MagicDNS do Tailscale |
