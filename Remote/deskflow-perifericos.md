# 🖱️ Deskflow — Compartilhamento de Teclado e Mouse (Software KVM)

> Configuração do Deskflow (sucessor open-source do Synergy/Barrier) para controlar múltiplas máquinas — **Arch Linux (Wayland/Hyprland)** e **Windows** — utilizando apenas um teclado e um mouse físicos, movendo o cursor continuamente entre as bordas das telas.

---

## 📋 Visão Geral e Arquitetura

* **Categoria:** Produtividade / Periféricos / Software KVM
* **Papel na Topologia:**
  * **Server (Arch Linux + Hyprland):** Máquina onde o teclado e o mouse físicos estão conectados. Captura os eventos de entrada via portal Wayland (`xdg-desktop-portal-hyprland` + `libei`) e transmite pela rede.
  * **Client (Windows):** Máquina secundária (notebook ou segunda estação) que recebe os eventos de mouse e teclado criptografados via TLS.
* **Comunicação:** TCP na porta padrão `24800` com criptografia TLS e verificação de impressão digital (*fingerprint*) entre pares.

```mermaid
flowchart LR
    subgraph Arch["🐧 Arch Linux + Hyprland (Server)"]
        Perif["⌨️🖱️ Teclado & Mouse Físicos"]
        Portal["xdg-desktop-portal-hyprland\n(InputCapture + libei)"]
        Server["Deskflow Server\nTCP :24800 (TLS)"]
    end

    subgraph Rede["Rede Local (LAN) ou Tailscale (100.64.0.0/10)"]
        Tunnel["Fluxo Criptografado TLS\n(Cursor, Teclas e Atalhos)"]
    end

    subgraph Win["🪟 Windows (Client)"]
        Client["Deskflow Client\n(Daemon / Background Service)"]
        Screen["Monitor Secundário\n(Estendido à Direita/Esquerda)"]
    end

    Perif --> Portal --> Server
    Server <-->|"TCP 24800"| Tunnel
    Tunnel <--> Client --> Screen
```

---

## ⚙️ Pré-requisitos e Portas de Rede

### Portas Utilizadas
| Protocolo | Porta Padrão | Direção | Finalidade |
| :--- | :--- | :--- | :--- |
| **TCP** | `24800` | Cliente $\rightarrow$ Servidor | Canal principal de controle, cursor, teclado e verificação TLS |

### Regras Importantes de Topologia (Wayland / Hyprland)
1. **Use sempre o Arch Linux (Hyprland) como Server:** O `xdg-desktop-portal-hyprland` implementa o protocolo `InputCapture` (captura de cursor na borda da tela), mas ainda não implementa o portal `RemoteDesktop` exigido para atuar como cliente Wayland nativo.
2. **Nomes de Host (Hostname):** Cada máquina é identificada no grafo de telas pelo seu `hostname` (verifique com `hostname` no terminal do Linux e no PowerShell do Windows).

---

## 🚀 Instalação e Configuração por Plataforma

### 🐧 Arch Linux (Server — Hyprland / Wayland)

#### 1. Instalação dos Pacotes
O Deskflow está disponível diretamente nos repositórios oficiais do Arch Linux, junto com as dependências de portal Wayland e emulação de entrada:

```bash
sudo pacman -S --needed deskflow xdg-desktop-portal-hyprland libei libportal
```

#### 2. Liberação no Firewall (UFW)
Libere a porta `24800/TCP` apenas na sua rede local confiável e/ou na interface do **Tailscale**:

```bash
# Via Tailscale (recomendado para segurança máxima)
sudo ufw allow in on tailscale0 to any port 24800 proto tcp

# E/ou na rede local (ajuste a sub-rede conforme seu roteador, ex.: 192.168.1.0/24)
sudo ufw allow from 192.168.1.0/24 to any port 24800 proto tcp

sudo ufw reload
```

#### 3. Configuração Inicial da Interface (Server)
1. Inicie o **Deskflow** no Hyprland (`deskflow`).
2. Na tela inicial, selecione **Use this computer's keyboard and mouse (Server)**.
3. Anote o nome exibido em **Computer name** (ex.: `arch-desktop`) e o endereço IP exibido na interface.
4. Clique em **Configure Server** (ou **Settings > Server Configuration**) e arraste o ícone de um novo monitor para a posição física correspondente ao seu Windows (ex.: à direita ou à esquerda do `arch-desktop`), definindo o **Screen name** exato do Windows (ex.: `win-laptop`).
5. Clique em **Start**. Na primeira execução no Hyprland, uma caixa de diálogo do `xdg-desktop-portal` solicitará permissão para **Input Capture** — confirme e autorize.

#### 4. Autostart Silencioso no Hyprland (`~/.config/hypr/deskflow.lua`)
Para iniciar o Deskflow minimizado na bandeja do sistema (*Waybar*) ao abrir a sessão do Hyprland, adicione o comando no seu script Lua (carregado via `exec-once` no `hyprland.conf`):

```lua
-- ~/.config/hypr/deskflow.lua
os.execute("hyprctl dispatch exec '[workspace special:tray silent] deskflow'")
```
> **Dica:** Nas configurações da interface do Deskflow (**Edit > Settings**), marque **Hide on startup** (`autoHide = true`) e **Close to tray** (`closeToTray = true`) para que ele rode discretamente em segundo plano.

---

### 🪟 Windows (Client — Notebook / Segunda Estação)

#### 1. Instalação via WinGet (PowerShell como Administrador)
```powershell
winget install -e --id Deskflow.Deskflow --accept-package-agreements --accept-source-agreements
```

#### 2. Configuração como Cliente
1. Abra o **Deskflow** no Windows.
2. Selecione **Use another computer's shared keyboard and mouse (Client)**.
3. Verifique o **Computer name** do Windows (ex.: `win-laptop`) — ele deve ser idêntico ao nome cadastrado no layout de telas do servidor Arch Linux.
4. No campo **Server IP / Hostname**, informe o IP local do Arch Linux ou o nome **MagicDNS** do Tailscale (ex.: `arch-desktop`).
5. Clique em **Start**.
6. Na primeira conexão, tanto o Windows quanto o Arch Linux exibirão um alerta de segurança com o **Fingerprint SHA-256** do certificado TLS — clique em **Accept / Trust** em ambas as máquinas para parear definitivamente.

#### 3. Ajuste Recomendado: Serviço em Segundo Plano e Escala de Scroll
* **Tela de Bloqueio e UAC:** Em **Edit > Settings**, mantenha o serviço de background (*Daemon*) ativado no Windows para que o mouse e o teclado continuem funcionando mesmo na tela de login (`Win + L`) ou em janelas de administrador (UAC).
* **Sensibilidade da Roda do Mouse (Scroll):** Caso a rolagem no Windows pareça acelerada ao vir de um mouse de alta precisão no Wayland, acesse **Edit > Settings > Client** e reduza **Vertical Scroll Scale** (`yScrollScale`) para `0.2` ou `0.3`.

---

## 🔧 Arquivo de Configuração Declarativo (`Deskflow.conf`)

O Deskflow armazena suas preferências principais em `~/.config/Deskflow/Deskflow.conf` (Linux) e `%LOCALAPPDATA%\Deskflow\Deskflow.conf` (Windows). Exemplo de referência para o servidor:

```ini
[General]
autoHide=true
closeToTray=true
symbolicTrayIcon=true

[Core]
coreMode=2
computerName=arch-desktop
port=24800
preventSleep=true

[Security]
tlsEnabled=true
checkPeerFingerprints=true
keySize=2048
```

---

## 🔗 Integração com o Restante do Setup

### 1. Deskflow + Tailscale (Conexão Estável sem IP Fixo no Roteador)
Em vez de depender de IPs DHCP da rede Wi-Fi que mudam a cada reinicialização, aponte o cliente Windows para o nome **MagicDNS** do Arch Linux (`arch-desktop`) ou para o IP fixo `100.x.y.z` da Tailnet:
* Garante que o tráfego tenha dupla camada de proteção (TLS do Deskflow + WireGuard do Tailscale).
* Funciona mesmo se uma máquina estiver no cabo Ethernet e a outra no Wi-Fi ou roteador secundário.

### 2. Quando Usar Deskflow vs. Sunshine/Moonlight
| Cenário de Uso | Ferramenta Ideal | Motivo |
| :--- | :--- | :--- |
| Notebook Windows rodando **nativamente** ao lado do PC Arch Linux (dois sistemas operacionais ativos) | **Deskflow** | Zero latência de vídeo, usa a GPU local de cada máquina e compartilha periféricos sem compressão |
| Notebook Windows atuando apenas como **monitor estendido do Arch Linux** (`HEADLESS-2`) | **Sunshine + Moonlight** | Estende o próprio desktop Hyprland com janelas Wayland nativas na tela do notebook |

---

## ⚡ Cheat Sheet de Comandos e Atalhos

| Comando / Ação | Onde Executar | O que faz |
| :--- | :--- | :--- |
| `deskflow` | Arch Linux | Inicia a interface gráfica e o serviço do Deskflow |
| `ss -tulpn \| grep 24800` | Arch Linux | Verifica se o servidor está escutando na porta `24800/TCP` |
| `hostname` | Linux / Windows | Exibe o nome exato da máquina exigido na configuração de telas |
| `ScrollLock` (padrão) | Teclado físico | Trava o cursor na tela atual (evita troca acidental em jogos ou bordas) |
| **Reload / Restart** (Bandeja) | Linux / Windows | Reconecta imediatamente após suspensão ou troca de rede |

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| Cursor bate na borda da tela no Hyprland e não passa para o Windows | Permissão do portal `InputCapture` negada ou `xdg-desktop-portal-hyprland` parado | Reinicie o portal (`systemctl --user restart xdg-desktop-portal-hyprland`) e reinicie o Deskflow aceitando o prompt |
| Erro `WARNING: failed to connect to server` no Windows | Porta `24800/TCP` bloqueada no firewall do Arch Linux ou nome do host divergente | Verifique a regra no `ufw` e confirme se o `computerName` do Windows bate exatamente com o cadastrado no servidor |
| Área de transferência (Copiar/Colar) não sincroniza a partir do Hyprland | O `xdg-desktop-portal-hyprland` ainda não implementa a interface `org.freedesktop.impl.portal.Clipboard` exigida pelo Deskflow 1.27+ | Para texto/arquivos entre máquinas, use `tailscale file cp` (Taildrop) ou o fork comunitário `deskflow-hyprland-clipboard` (que adiciona fallback via `ext-data-control-v1`) |
| Roda do mouse pula dezenas de linhas de uma vez no Windows | Diferença de eventos `REL_WHEEL_HI_RES` entre Wayland (`libei`) e Windows | No cliente Windows, acesse **Settings > Client** e ajuste `yScrollScale` para `0.1` – `0.3` |
| Falha de TLS após reinstalar uma das máquinas | Fingerprint do certificado antigo salvo em `TrustedServers` / `TrustedClients` | Remova o arquivo de fingerprints antigos em `~/.config/Deskflow/TLS/` (Linux) ou `%LOCALAPPDATA%\Deskflow\TLS\` (Windows) e aceite o novo pareamento |
