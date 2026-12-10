# Acesso Remoto e Espelhamento de Tela no Arch Linux (Wayland / Hyprland)

Guia completo de arquitetura, instalação, configuração de rede e pareamento para acessar e controlar um desktop **Arch Linux rodando Wayland (Hyprland)** a partir de **Windows, Linux, iPhone (iOS) e Android**, tanto na rede local quanto fora de casa via VPN mesh.

---

## 1. O que é e por que essa arquitetura é necessária?

Ferramentas tradicionais de acesso remoto (como AnyDesk, TeamViewer ou VNC legado) dependem do servidor gráfico **X11 (Xorg)** para capturar imagens e simular eventos de mouse/teclado. Em compositores **Wayland** modernos — como o **Hyprland** —, o isolamento de segurança entre janelas bloqueia essas ferramentas, resultando em tela preta ou falha de conexão.

Para contornar essa limitação nativa com latência mínima e aceleração por hardware, utilizamos uma stack dividida em três camadas:

1. **Sunshine (Servidor / Host no Arch Linux):** Captura a saída de vídeo diretamente via KMS/Wayland (`wlroots` / `wlr-screencopy`) e injeta entradas virtuais de mouse e teclado pelo dispositivo `/dev/uinput` do kernel.
2. **Moonlight (Cliente nos dispositivos):** Recebe o fluxo de vídeo decodificado por hardware (HEVC/H.265 ou H.264) e envia gestos de toque (modo trackpad) e atalhos de teclado de volta para o host.
3. **Tailscale (Rede Mesh Privada / WireGuard):** Cria um túnel criptografado ponto a ponto (`100.x.x.x`) entre todos os dispositivos da mesma conta, eliminando a necessidade de abrir portas no roteador (Port Forwarding) ou configurar IP fixo/DDNS.

---

## 2. Instalação e Configuração do Host (Arch Linux + Hyprland)

### 2.1. Instalar Sunshine e Tailscale

O `tailscale` está nos repositórios oficiais do Arch Linux, enquanto o `sunshine` é instalado via AUR (usando `yay` ou `paru`) ou Flatpak:

```bash
# Instalar o Tailscale pelo repositório oficial
sudo pacman -S tailscale

# Instalar o Sunshine pelo AUR (escolha o seu helper)
yay -S sunshine
# ou: paru -S sunshine
```

### 2.2. Liberar permissão de mouse e teclado virtuais (`uinput`)

No Wayland, o Sunshine precisa de permissão de usuário para criar dispositivos virtuais de entrada no kernel Linux:

```bash
echo 'KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess"' | sudo tee /etc/udev/rules.d/60-sunshine.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```

### 2.3. Ativar e autenticar o Tailscale

Inicie o daemon do Tailscale e vincule a máquina à sua conta através do link gerado no terminal:

```bash
sudo systemctl enable --now tailscaled
sudo tailscale up

# Verificar o IPv4 atribuído ao Arch Linux (faixa 100.x.x.x)
tailscale ip -4
```

> **Nota:** Anote o IP exibido pelo comando `tailscale ip -4` (ex.: `100.113.182.64`). Esse será o endereço fixo do seu Arch Linux dentro da rede Tailscale.

### 2.4. Configurar o `sunshine.conf` para IPv4 e Tailscale

Por padrão, o Sunshine pode subir escutando apenas em IPv6 ou recusar conexões vindas da sub-rede do Tailscale. Crie/atualize o arquivo de configuração garantindo suporte explícito a IPv4:

```bash
mkdir -p ~/.config/sunshine

# Remove entradas antigas conflitantes, se existirem
sed -i '/^origin_web_ui_allowed/d; /^address_family/d' ~/.config/sunshine/sunshine.conf 2>/dev/null || true

# Aplica IPv4 e libera origem de interface web
printf "\norigin_web_ui_allowed = wan\naddress_family = ipv4\n" >> ~/.config/sunshine/sunshine.conf
```

### 2.5. Correção crítica de Rede e Firewall no Arch Linux (`rp_filter` + `nftables` / `iptables`)

No Arch Linux, dois bloqueios silenciosos impedem o Moonlight de conectar pela interface `tailscale0` mesmo quando o `tailscale ping` funciona:
1. O parâmetro do kernel `rp_filter=1` (Reverse Path Filtering estrito) descarta pacotes que entram pela interface virtual da VPN.
2. Regras de firewall (`nftables`, `ufw` ou `iptables`) bloqueiam as portas TCP/UDP do Sunshine (`47984–48010`) na interface `tailscale0` e são resetadas após reiniciar o PC.

Para corrigir imediatamente e tornar permanente a cada boot via `systemd`:

```bash
# 1. Tornar permanente o ajuste de rota reversa (rp_filter = 2) no sysctl
printf "net.ipv4.conf.all.rp_filter = 2\nnet.ipv4.conf.default.rp_filter = 2\n" | sudo tee /etc/sysctl.d/99-tailscale.conf
sudo sysctl --system

# 2. Caso utilize UFW ou Firewalld, liberar a interface tailscale0 permanentemente
command -v ufw >/dev/null && sudo ufw allow in on tailscale0
command -v firewall-cmd >/dev/null && sudo firewall-cmd --zone=trusted --add-interface=tailscale0 --permanent && sudo firewall-cmd --reload

# 3. Criar serviço systemd para garantir a liberação no nftables/iptables em todo boot
sudo tee /etc/systemd/system/tailscale-sunshine-fw.service > /dev/null << 'EOF'
[Unit]
Description=Liberar interface tailscale0 para o Sunshine
After=network-online.target tailscaled.service nftables.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/sysctl -w net.ipv4.conf.all.rp_filter=2 net.ipv4.conf.default.rp_filter=2
ExecStart=/bin/sh -c 'command -v nft >/dev/null && nft list tables | grep -q "inet filter" && nft insert rule inet filter input iifname "tailscale0" accept || true'
ExecStart=/usr/sbin/iptables -I INPUT -i tailscale0 -j ACCEPT

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now tailscale-sunshine-fw.service
```

### 2.6. Primeira inicialização e criação de credenciais

Inicie o Sunshine em segundo plano:

```bash
nohup sunshine >/tmp/sunshine.log 2>&1 &
```

1. Caso apareça a janela nativa do Hyprland **"Select what to share"**, selecione seu monitor principal (ex.: `HDMI-A-1`), marque **Remember this choice for future requests** e clique em **Share**.
2. No navegador do Arch Linux, acesse `https://localhost:47990`, aceite o aviso de certificado local autoassinado e crie seu **Usuário** e **Senha** administrativos.

> **Recuperação de senha:** Caso esqueça o login do painel web do Sunshine no futuro, basta encerrar o processo (`pkill -9 sunshine`), apagar o arquivo de estado (`rm -f ~/.config/sunshine/sunshine_state.json`), iniciar o servidor novamente e cadastrar novas credenciais em `https://127.0.0.1:47990`.

### 2.7. Autostart no Hyprland (Configuração Lua e `.conf`)

Para que o Sunshine inicie automaticamente em segundo plano sempre que você fizer login no Hyprland (sem duplicar processos ao recarregar a configuração):

* **Em arquivos Lua (`~/.config/hypr/*.lua`):**
  ```lua
  os.execute("sh -c 'sleep 2 && pgrep -x sunshine >/dev/null || nohup sunshine >/tmp/sunshine.log 2>&1 &' &")
  ```

* **Em arquivos tradicionais (`~/.config/hypr/hyprland.conf`):**
  ```ini
  exec-once = sh -c 'sleep 2 && pgrep -x sunshine >/dev/null || nohup sunshine >/tmp/sunshine.log 2>&1 &'
  ```

### 2.8. Desbloqueio automático da tela (`hyprlock`) ao conectar

O Wayland bloqueia a captura de imagem enquanto o `hyprlock` está ativo (gerando tela preta no cliente). Para desbloquear a sessão de forma segura assim que um dispositivo conectar pelo Moonlight — **sem usar `pkill -9 hyprlock`, que trava o Hyprland em tela vermelha**:

1. Acesse `https://localhost:47990` > **Configuração** > **Geral** > **Preparação de Comandos**.
2. Clique em **Adicionar**.
3. No campo **Fazer comando** (*Do Command*), insira:
   ```bash
   pkill -USR1 hyprlock
   ```
4. *(Opcional)* No campo **Desfazer comando** (*Undo Command*), insira o comando abaixo caso queira que o PC bloqueie novamente ao fechar o Moonlight:
   ```bash
   pidof hyprlock || hyprlock &
   ```
5. Clique em **Salvar** no final da página e depois em **Aplicar** no topo.

---

## 3. Instalação nos Clientes (Windows, Linux, iPhone e Android)

Em **todos** os dispositivos clientes, a regra é a mesma: instale o **Tailscale** (logado na mesma conta do Arch Linux) e o **Moonlight**.

### 3.1. Windows (Notebook ou Desktop)

1. **Tailscale:** Baixe em `https://tailscale.com/download/windows`, instale e faça login pelo ícone na bandeja do sistema.
2. **Moonlight:** Instale via `winget` no PowerShell ou baixe o instalador em `https://moonlight-stream.org`:
   ```powershell
   winget install MoonlightGameStreamingProject.Moonlight
   ```
3. **Configurações recomendadas no Moonlight (Windows):**
   * **Resolution / FPS:** `1080p` e `60 FPS` (ou resolução nativa da tela).
   * **Video Bitrate:** `20 Mbps` (Wi-Fi local) ou `10–15 Mbps` (dados móveis / rede externa).
   * **Video Codec:** `HEVC (H.265)` ou `Automatic`.
   * **Capture system keyboard shortcuts:** `Always` (envia a tecla `Super`/Windows e `Alt+Tab` diretamente para o Hyprland em vez do Windows).
   * **Atalhos úteis no Windows:**
     * `Ctrl + Alt + Shift + Q`: Encerra a sessão de streaming e volta ao menu do Moonlight.
     * `Ctrl + Alt + Shift + Z`: Libera/captura o cursor do mouse entre o Linux e o Windows.
     * `Ctrl + Alt + Shift + X`: Alterna entre tela cheia e janela.

### 3.2. Linux (Outra máquina Linux)

1. **Tailscale:**
   ```bash
   # Arch Linux
   sudo pacman -S tailscale && sudo systemctl enable --now tailscaled && sudo tailscale up

   # Ubuntu / Debian
   curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up
   ```
2. **Moonlight:**
   ```bash
   # Via Flatpak (universal para qualquer distro)
   flatpak install flathub com.moonlight_stream.Moonlight
   flatpak run com.moonlight_stream.Moonlight

   # Ou via AUR no Arch Linux
   yay -S moonlight-qt
   ```

### 3.3. iPhone / iPad (iOS / iPadOS)

1. Instale **Tailscale** e **Moonlight Game Streaming** pela App Store.
2. Abra o **Tailscale**, faça login na mesma conta e ative a chave **VPN**.
3. No iPhone, abra **Ajustes > Apps > Moonlight** e garanta que a permissão **Rede Local** esteja ativada.
4. **Configurações recomendadas no Moonlight (iOS):**
   * **On-Screen Controls:** `Off` (remove os joysticks e botões virtuais da tela).
   * **Touch Mode:** `Touchpad` (1 dedo move/clica, 2 dedos rolam/clique direito, **toque com 3 dedos** abre o teclado virtual com barra de teclas especiais `Super`, `Ctrl`, `Esc` e setas).
   * **Resolution:** `1080p` (`1920 x 1080`).
   * **Frame Rate:** `60 FPS` (Wi-Fi) ou `30 FPS` (4G/5G).
   * **Bitrate:** `20.0 Mbps` (Wi-Fi) ou `8.0–12.0 Mbps` (4G/5G).
   * **Optimize Game Settings:** `No`.
   * **Preferred Codec:** `HEVC`.
   * **Frame Pacing Preference:** `Lowest Latency`.

### 3.4. Android

1. Instale **Tailscale** e **Moonlight Game Streaming** pela Google Play Store (ou F-Droid).
2. Abra o **Tailscale**, faça login na mesma conta e autorize o perfil de **VPN** no Android.
3. **Configurações recomendadas no Moonlight (Android):**
   * **On-screen controls:** Desmarcado (`Off`).
   * **Touchscreen trackpad mode:** Ativado (usa a tela como trackpad relativo em vez de toque direto).
   * **Video resolution / FPS:** `1080p` / `60 FPS`.
   * **Video bitrate:** `20 Mbps` (Wi-Fi) ou `8–12 Mbps` (dados móveis).
   * **Video frame pacing:** `Prefer lowest latency`.
   * **Codec:** `HEVC (H.265)`.
   * **Atalho de teclado:** Toque com **três dedos** na tela para abrir o teclado virtual do Android.

---

## 4. Como Conectar e Parear Qualquer Dispositivo no Arch Linux

1. Garanta que o **Tailscale** esteja conectado tanto no Arch Linux quanto no dispositivo cliente.
2. No cliente, abra o **Moonlight** e clique/toque em **Add Host Manually** (`+`).
3. Digite **apenas o IPv4 do Tailscale do Arch Linux** (ex.: `100.113.182.64`), **sem `http://` e sem `:47990`**.
4. Toque **uma única vez** no ícone do computador que aparecerá com um cadeado; o Moonlight exibirá um **código PIN de 4 dígitos**.
5. No navegador do Arch Linux, abra `https://localhost:47990`, clique na aba **PIN**, selecione o dispositivo correspondente no menu suspenso, digite os **4 dígitos**, dê um nome ao dispositivo e clique em **Mandar**.
6. Após o cadeado sumir, selecione o perfil **Desktop** para iniciar o controle remoto.

---

## 5. Solução de Problemas Comuns (Troubleshooting)

| Sintoma | Causa Provável | Solução |
| :--- | :--- | :--- |
| **`Could not connect to host`** | Sunshine fechado no PC, Tailscale desligado no cliente, porta `:47990` digitada no Moonlight ou `rp_filter=1` bloqueando `tailscale0`. | Verifique se as portas `479` estão abertas no PC (`ss -tulpn \| grep 479`), confirme que digitou apenas o IP `100.x.x.x` no Moonlight e reaplique o serviço `tailscale-sunshine-fw.service`. |
| **`Certificate verification failed` / `Pareamento Falhou`** | Cache de certificado antigo no cliente após resetar o Sunshine, ou múltiplos cliques geraram vários PINs pendentes. | No PC: `pkill -9 sunshine && rm -rf ~/.config/sunshine/credentials ~/.config/sunshine/sunshine_state.json && nohup sunshine >/tmp/sunshine.log 2>&1 &`. No cliente: apague o PC salvo (*Delete PC*), adicione o IP novamente e toque apenas uma vez para gerar o PIN. |
| **Erro ao abrir aplicações no Moonlight** | Sintaxe inválida no `apps.json` ou `global_prep_cmd` alterado manualmente. | Remova o arquivo customizado para o Sunshine recriar o perfil padrão: `pkill -9 sunshine && rm -f ~/.config/sunshine/apps.json && nohup sunshine >/tmp/sunshine.log 2>&1 &`. |
| **Tela preta ao conectar** | Sessão bloqueada pelo `hyprlock` ou falta de permissão inicial de captura no portal Wayland. | Configure `pkill -USR1 hyprlock` em **Preparação de Comandos** no painel do Sunshine ou toque com 3 dedos para abrir o teclado e digitar sua senha. |
