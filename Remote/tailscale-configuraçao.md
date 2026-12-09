# 🌐 Tailscale — Rede Mesh Privada e Acesso Remoto Seguro

> Configuração completa do Tailscale (baseado em WireGuard) para interligar estações de trabalho (Arch Linux e Windows) e dispositivos móveis (Android e iOS) em uma rede privada criptografada ponta a ponta, sem exposição de portas no roteador.

---

## 📋 Visão Geral e Arquitetura

* **Categoria:** Rede / VPN Mesh / Acesso Remoto
* **Protocolo base:** WireGuard (conexões diretas P2P com NAT traversal automático e fallback via servidores DERP)
* **Plataformas cobertas:** Arch Linux | Windows | Android | iOS
* **Principais recursos utilizados:** MagicDNS, Tailscale SSH, Exit Node, Subnet Routing e Unattended Mode

```mermaid
flowchart TB
    subgraph Tailnet["Tailnet Privada (100.64.0.0/10 • WireGuard E2E)"]
        Arch["🐧 Arch Linux (Host Principal)\nMagicDNS: arch-desktop\nSSH • Serviços Locais • Exit Node"]
        Win["🪟 Windows (Desktop / Notebook)\nMagicDNS: win-workstation\nRDP • Unattended Mode"]
        Android["🤖 Android\nAlways-On VPN\nTermux / SSH / Clientes Remotos"]
        iOS["🍎 iPhone / iPad (iOS)\nOn-Demand VPN\nSSH / Acesso Remoto"]
    end

    Arch <-->|"P2P Direto (UDP)"| Win
    Arch <-->|"P2P / DERP"| Android
    Arch <-->|"P2P / DERP"| iOS
    Win <-->|"P2P / DERP"| Android
```

---

## ⚙️ Pré-requisitos

* Conta ativa no [Tailscale Admin Console](https://login.tailscale.com/admin) (Google, GitHub, Microsoft ou provedor OIDC).
* **MagicDNS** habilitado no painel administrativo (**DNS > Enable MagicDNS**) para acessar máquinas pelo nome (ex.: `ssh usuario@arch-desktop`) em vez de decorar IPs `100.x.y.z`.
* Permissões de administrador (`sudo` no Linux / Administrador no Windows) para criar a interface virtual `tailscale0` / WinTun.

---

## 🚀 Instalação e Configuração por Plataforma

### 🐧 Arch Linux

#### 1. Instalação e Ativação do Daemon
```bash
# Instalar o pacote oficial
sudo pacman -S --needed tailscale

# Habilitar e iniciar o serviço em segundo plano
sudo systemctl enable --now tailscaled
```

#### 2. Autenticação e Permissão de Operador (Sem `sudo` no dia a dia)
```bash
# Conectar à tailnet (abrirá o link de autenticação no navegador)
sudo tailscale up

# Permitir que seu usuário controle o Tailscale sem precisar de sudo
sudo tailscale set --operator=$USER
```

#### 3. Integração DNS (MagicDNS) e NetworkManager
Para evitar conflitos de DNS e impedir que o NetworkManager tente gerenciar a interface virtual do Tailscale:

```bash
# 1. Habilitar systemd-resolved (recomendado para MagicDNS)
sudo systemctl enable --now systemd-resolved
sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

# 2. Marcar a interface tailscale0 como não gerenciada pelo NetworkManager
sudo mkdir -p /etc/NetworkManager/conf.d
cat << 'EOF' | sudo tee /etc/NetworkManager/conf.d/99-tailscale.conf
[keyfile]
unmanaged-devices=interface-name:tailscale0
EOF

sudo systemctl reload NetworkManager
```

#### 4. Ícone na Bandeja do Sistema (Opcional — Hyprland / Waybar)
Disponível nativamente no cliente Linux para alternar perfis ou Exit Nodes rapidamente:
```bash
# Habilitar autostart via systemd user
tailscale configure systray --enable-startup=systemd
systemctl --user enable --now tailscale-systray.service
```

#### 5. Regra de Firewall (UFW, caso ativo)
Se você utiliza `ufw` no Arch Linux, libere o tráfego interno da interface `tailscale0`:
```bash
sudo ufw allow in on tailscale0
sudo ufw reload
```

---

### 🪟 Windows (10 / 11)

#### 1. Instalação via WinGet (PowerShell como Administrador)
```powershell
winget install -e --id Tailscale.Tailscale --accept-package-agreements --accept-source-agreements
```

#### 2. Autenticação e Modo Autônomo (*Unattended Mode*)
1. Abra o ícone do **Tailscale** na bandeja do sistema (canto inferior direito, próximo ao relógio) e clique em **Log in**.
2. Conclua a autenticação no navegador.
3. **Configuração crítica para acesso remoto:** Clique com o botão direito no ícone do Tailscale > **Preferences** > marque **Run unattended** (ou execute via PowerShell como Administrador):
   ```powershell
   tailscale set --unattended
   ```
   > **Por que isso importa?** Sem o *Unattended Mode*, o túnel VPN só sobe após o login interativo na tela do Windows. Com ele ativado, o serviço inicia junto com o boot, permitindo conectar via RDP ou SSH mesmo após reiniciar a máquina remotamente.

#### 3. Firewall do Windows (Liberar RDP / Serviços na Tailnet)
Garanta que o perfil de rede da interface **Tailscale** permita conexões de entrada (ex.: Área de Trabalho Remota na porta `3389`):
```powershell
# Permitir tráfego na interface Tailscale (Perfil Privado)
Get-NetConnectionProfile -InterfaceAlias "Tailscale" | Set-NetConnectionProfile -NetworkCategory Private
```

---

### 🤖 Android

#### 1. Instalação
* Instale via **Google Play Store** ou **F-Droid** (pacote `com.tailscale.ipn`).
* Abra o aplicativo, toque em **Sign in** e autentique com a mesma conta da sua tailnet.
* Aceite a solicitação do sistema para criar a conexão VPN.

#### 2. Ajustes para Conexão Persistente (Evitar Quedas em Segundo Plano)
O gerenciamento agressivo de bateria do Android costuma encerrar túneis VPN ociosos. Ajuste dois pontos:

1. **Otimização de Bateria:**
   * Vá em **Configurações > Aplicativos > Tailscale > Bateria**.
   * Selecione **Sem restrições** (*Unrestricted*).
2. **VPN Sempre Ativa (*Always-On VPN*):**
   * Vá em **Configurações > Rede e Internet > VPN**.
   * Toque no ícone de engrenagem ao lado de **Tailscale**.
   * Ative **VPN sempre ativa** (*Always-on VPN*). *(Deixe "Bloquear conexões sem VPN" desativado para não perder internet caso desative o Tailscale manualmente).*

---

### 🍎 iOS (iPhone / iPad)

#### 1. Instalação
* Instale o **Tailscale** pela **App Store**.
* Abra o app, toque em **Sign in** e conclua o login.
* Quando solicitado pelo iOS, toque em **Allow** para adicionar as configurações de VPN e confirme com Face ID / Touch ID ou código do aparelho.

#### 2. Conexão Automática (*VPN On Demand*)
Para que o iPhone se conecte automaticamente à sua rede privada sempre que sair do Wi-Fi de casa (ou em qualquer rede externa):

1. Abra o aplicativo **Tailscale** no iOS.
2. Toque no ícone de perfil/configurações no canto superior direito.
3. Acesse **VPN On Demand**.
4. Ative **Enable VPN On Demand** e defina o comportamento desejado:
   * **On Cellular / Wi-Fi:** Mantém o túnel ativo em qualquer rede, reconectando automaticamente após troca de torre ou modo avião.
   * **Exceções de SSID (opcional):** Adicione o nome do seu Wi-Fi residencial caso queira que o Tailscale desconecte automaticamente quando estiver em casa.

---

## 🔗 Recursos Avançados e Integrações

### 1. Tailscale SSH (Acesso sem Gerenciar Chaves `.ssh`)
Permite autenticar sessões SSH usando a própria identidade da tailnet, eliminando a necessidade de distribuir chaves públicas entre celular, Windows e Linux.

* **Ativar no Arch Linux (servidor):**
  ```bash
  tailscale set --ssh
  ```
* **Conectar de qualquer dispositivo da tailnet:**
  ```bash
  ssh seu_usuario@arch-desktop
  ```

### 2. Exit Node (Usar o Host como Saída Segura de Internet)
Útil para navegar em redes Wi-Fi públicas (cafés, aeroportos, faculdade) roteando todo o tráfego criptografado pelo seu computador de casa:

* **No Arch Linux (anunciar como Exit Node):**
  ```bash
  # Habilitar IP forwarding no kernel
  echo 'net.ipv4.ip_forward = 1' | sudo tee /etc/sysctl.d/99-tailscale.conf
  echo 'net.ipv6.conf.all.forwarding = 1' | sudo tee -a /etc/sysctl.d/99-tailscale.conf
  sudo sysctl -p /etc/sysctl.d/99-tailscale.conf

  # Anunciar o nó
  tailscale set --advertise-exit-node
  ```
* **Aprovação:** No [Admin Console](https://login.tailscale.com/admin/machines), clique nos três pontos (`...`) da máquina > **Edit route settings** > marque **Use as exit node**.
* **Ativar no cliente (Android / iOS / Windows):** Abra o menu do Tailscale > **Exit Node** > selecione `arch-desktop`.

### 3. Coexistência com Outras VPNs (Linux)
O Tailscale marca seus pacotes com `fwmark 524288` (`0x80000`). Caso utilize outra VPN comercial simultaneamente no Arch Linux (como ProtonVPN ou Mullvad), configure-a para ignorar pacotes com essa marcação ou habilite o *Local Network Sharing* no cliente da VPN para evitar perda de rota com a faixa `100.64.0.0/10`.

---

## ⚡ Cheat Sheet de Comandos

| Comando | O que faz |
| :--- | :--- |
| `tailscale status` | Lista todos os dispositivos da tailnet, IPs e tipo de conexão (`direct` ou `relay`). |
| `tailscale ip -4` | Exibe apenas o endereço IPv4 Tailscale (`100.x.y.z`) da máquina atual. |
| `tailscale ping <host>` | Testa latência e verifica se a conexão fechou túnel P2P direto ou via DERP. |
| `tailscale set --ssh` | Habilita o servidor Tailscale SSH nativo na máquina Linux. |
| `tailscale set --exit-node=<host>` | Roteia todo o tráfego de saída da máquina atual através do Exit Node informado. |
| `tailscale set --exit-node=` | Desativa o uso de Exit Node e restaura a saída normal de internet. |
| `tailscale file cp <arq> <host>:` | Envia um arquivo diretamente para outro dispositivo da tailnet via **Taildrop**. |
| `tailscale up --reset` | Limpa flags antigas e restaura a configuração padrão de conexão do nó. |

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| `Access denied: checkprefs` ao rodar `tailscale set` | Usuário comum sem permissão de operador | Execute `sudo tailscale set --operator=$USER` uma única vez |
| Nomes MagicDNS não resolvem no Arch Linux | `systemd-resolved` inativo ou `/etc/resolv.conf` estático | Ative `systemd-resolved` e recrie o symlink para `/run/systemd/resolve/stub-resolv.conf` |
| Windows fica inacessível após reinicialização remota | Túnel aguardando login gráfico do usuário | Habilite `tailscale set --unattended` via PowerShell como Administrador |
| Túnel cai no Android quando a tela bloqueia | Economia de bateria encerrando o app em segundo plano | Defina bateria do Tailscale como **Sem restrições** e ative **VPN sempre ativa** |
| Conexão lenta (`relay "gru"` / DERP em vez de `direct`) | NAT simétrico rígido ou bloqueio UDP na rede local | Verifique `tailscale netcheck`; libere portas UDP se estiver atrás de firewall corporativo |
