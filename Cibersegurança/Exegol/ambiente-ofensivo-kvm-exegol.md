# 🐉 Ambiente Ofensivo no Arch Linux: QEMU/KVM (Kali Linux) & Exegol

> Arquitetura híbrida para pentest, CTF, análise de malware e pesquisa de vulnerabilidades no Arch Linux — combinando máquinas virtuais completas (QEMU/KVM + Kali Linux) com containers ofensivos modulares (Exegol) operando em paralelo com e sem túnel VPN.

---

## 📋 Visão Geral e Arquitetura

* **Categoria:** Cybersecurity / Segurança Ofensiva / Virtualização & Containers
* **Plataforma alvo:** Arch Linux (Host principal)
* **Camada 1 — QEMU/KVM + `virt-manager` (Kali Linux):** Virtualização com aceleração de hardware (`VT-x` / `AMD-V`) e kernel independente. Ideal para cenários que exigem módulos de kernel próprios, snapshots completos de disco, testes de Wi-Fi/USB passthrough ou análise isolada.
* **Camada 2 — Exegol (Docker Engine):** Containers ofensivos pré-configurados com centenas de ferramentas prontas para uso, compartilhamento direto de diretórios (`/workspace`) e isolamento de túnel VPN por container.
  * **Instância Sem VPN (`exegol-clean`):** Opera na rede local/direta para auditorias internas, laboratórios locais (VMs KVM) e desenvolvimento de exploits.
  * **Instância Com VPN (`exegol-vpn`):** Abre um túnel OpenVPN ou WireGuard exclusivo dentro do container, sem afetar o tráfego do host Arch Linux nem o de outros containers.

```mermaid
flowchart TB
    subgraph Host["🐧 Host (Arch Linux)"]
        subgraph KVM["Camada 1: QEMU/KVM (libvirt)"]
            Kali["🐉 Kali Linux VM\nKernel Próprio • Snapshots\nRede NAT (virbr0: 192.168.122.0/24)"]
        end

        subgraph Docker["Camada 2: Exegol (Docker)"]
            ExClean["⚔️ Exegol (Sem VPN)\n--network host / bridge\nAuditorias Locais & Lab KVM"]
            ExVPN["🛡️ Exegol (Com VPN)\n--network docker + --vpn\nTúnel tun0 Isolado (HTB / THM / VPN)"]
        end

        Work["📂 ~/Workspaces (Host)\nCompartilhado via /workspace e virtiofs"]
    end

    ExClean <-->|"Acesso Direto Lab"| Kali
    ExVPN -->|"Tráfego Criptografado (tun0)"| RemoteLab((Alvos Remotos / Labs VPN))
    Work --- Kali
    Work --- ExClean
    Work --- ExVPN
```

---

## ⚙️ Pré-requisitos de Hardware e Kernel

Antes de instalar os pacotes, confirme que a virtualização por hardware está habilitada na BIOS/UEFI do host:

```bash
# Deve retornar VT-x (Intel) ou AMD-V (AMD)
LC_ALL=C lscpu | grep Virtualization

# Verificar se os módulos KVM estão carregados no kernel
lsmod | grep kvm
```

---

## 🖥️ Parte 1: QEMU/KVM + `virt-manager` + Kali Linux

### 1. Instalação dos Pacotes (Arch Linux)
Instala o hipervisor QEMU completo, o gerenciador gráfico `virt-manager`, suporte a UEFI (`edk2-ovmf`), TPM virtual (`swtpm`) e utilitários de rede NAT (`dnsmasq`):

```bash
sudo pacman -S --needed \
  qemu-full \
  libvirt \
  virt-manager \
  virt-viewer \
  dnsmasq \
  bridge-utils \
  openbsd-netcat \
  edk2-ovmf \
  swtpm \
  libguestfs
```

### 2. Permissões de Usuário e Configuração do `libvirt`

1. **Adicione seu usuário aos grupos `libvirt` e `kvm`:**
```bash
sudo usermod -aG libvirt,kvm $USER
```

2. **Configure o socket UNIX em `/etc/libvirt/libvirtd.conf`:**
Garante que seu usuário gerencie VMs sem precisar abrir o `virt-manager` como `root`:
```bash
sudo sed -i 's/^#unix_sock_group = "libvirt"/unix_sock_group = "libvirt"/' /etc/libvirt/libvirtd.conf
sudo sed -i 's/^#unix_sock_rw_perms = "0770"/unix_sock_rw_perms = "0770"/' /etc/libvirt/libvirtd.conf
```

3. **Ajuste o backend de firewall do `libvirt` (`/etc/libvirt/network.conf`):**
No Arch Linux moderno (que usa `nftables` / `iptables-nft`), definir explicitamente `nftables` evita falhas ao iniciar a rede virtual padrão `virbr0`:
```bash
echo 'firewall_backend = "nftables"' | sudo tee -a /etc/libvirt/network.conf
```

4. **Ative o daemon e a rede virtual padrão (`default`):**
```bash
sudo systemctl enable --now libvirtd.service
sudo virsh net-autostart default
sudo virsh net-start default
```
> **Importante:** Faça logout e login novamente na sua sessão para aplicar os grupos `libvirt` e `kvm`.

### 3. Deploy Rápido do Kali Linux no `virt-manager`

Você pode instalar o Kali via ISO tradicional ou importar a imagem oficial pré-construída para QEMU (`.qcow2`), que já vem pronta em segundos:

1. **Baixe e extraia a imagem oficial QEMU do Kali Linux** em [kali.org/get-kali/#kali-virtual-machines](https://www.kali.org/get-kali/#kali-virtual-machines) e mova o arquivo `.qcow2` para `/var/lib/libvirt/images/kali-linux.qcow2`.
2. Abra o **`virt-manager`** e clique em **Create a new virtual machine** (`Ctrl + N`).
3. Selecione **Import existing disk image** e aponte para `/var/lib/libvirt/images/kali-linux.qcow2`.
4. Defina o sistema operacional como **Debian testing** (ou **Kali Linux**), aloque **4096 MB+ de RAM** e **4+ vCPUs**.
5. Marque **Customize configuration before install**:
   * **CPUs:** Marque *Copy host CPU configuration* (`host-passthrough`) para desempenho nativo.
   * **Video:** Selecione **Virtio** (marque *3D acceleration* se desejar aceleração gráfica).
   * **Display Spice:** Garanta que o canal `spicevmc` esteja presente para habilitar copiar/colar e redimensionamento automático da janela.

#### Otimizações Dentro da VM Kali Linux
Após iniciar a VM (credenciais padrão da imagem pré-construída: `kali` / `kali` — altere imediatamente com `passwd`), instale o agente de integração gráfica:

```bash
sudo apt update && sudo apt install -y spice-vdagent qemu-guest-agent
sudo systemctl enable --now spice-vdagent qemu-guest-agent
```

---

## ⚔️ Parte 2: Containers Exegol (Com e Sem VPN)

### 1. Instalação do Docker e do Wrapper Exegol (Arch Linux)
O Exegol utiliza o Docker Engine nativo (o modo *Docker Rootless* não é suportado) e um wrapper Python gerenciado via `pipx`.

```bash
# 1. Instalar Docker, Git, Pipx e suporte X11 para apps gráficos (BurpSuite, BloodHound, Firefox)
sudo pacman -S --needed docker git python-pipx xorg-xhost

# 2. Habilitar e iniciar o daemon do Docker
sudo systemctl enable --now docker

# 3. Instalar o wrapper Exegol de forma isolada via pipx
pipx install exegol
pipx ensurepath
```

### 2. Alias de Execução e Suporte Gráfico (Wayland / Xwayland)
Para executar o Exegol sem adicionar seu usuário diretamente ao grupo `docker` (mantendo a segurança do host) e preservando as variáveis gráficas da sessão:

```bash
# Adicione ao seu ~/.bashrc ou ~/.zshrc
echo 'alias exegol="sudo -E $HOME/.local/bin/exegol"' >> ~/.bashrc
source ~/.bashrc
```

Antes de abrir ferramentas gráficas (como **Burp Suite**, **BloodHound** ou **Caido**) de dentro do container no Hyprland/Wayland, libere o acesso local ao Xwayland:
```bash
xhost +si:localuser:root
```

### 3. Download das Imagens Exegol
Na primeira execução, aceite o contrato (EULA) e baixe a imagem desejada (`full` para suíte completa ou `light` para imagem enxuta):

```bash
# Instala a imagem completa recomendada
exegol install full

# Verifica imagens e containers instalados
exegol info
```

---

## 🌐 Operando Containers Com e Sem VPN Simultaneamente

O grande diferencial do Exegol é manter containers separados por contexto de rede, evitando conflitos de rotas ou vazamento de tráfego.

### Cenário A: Container Sem VPN (Auditorias Locais, VMs KVM e Dev)
Por padrão, o Exegol inicia no modo `--network host`, compartilhando a pilha de rede do Arch Linux. Isso permite alcançar diretamente suas VMs do `virt-manager` (`192.168.122.x`) ou aplicações rodando em `localhost`.

```bash
# Cria e inicia um container chamado 'local-audit' vinculado ao diretório atual (-cwd)
mkdir -p ~/Workspaces/local-audit && cd ~/Workspaces/local-audit
exegol start local-audit full -cwd
```

### Cenário B: Container Com VPN (HackTheBox, TryHackMe, Pentest Externo)
Ao passar a flag `--vpn`, o Exegol cria a interface `tun0` e sobe o túnel OpenVPN/WireGuard **exclusivamente dentro do container**.

> **Dica de Isolamento (`--network docker`):** Se você pretende rodar o container **com VPN** ao mesmo tempo em que usa o container **sem VPN** (ou enquanto usa o Tailscale no host), adicione `--network docker`. Isso isola a tabela de roteamento do container em uma bridge própria do Docker, impedindo que as rotas empurradas pela VPN (`0.0.0.0/1` ou rotas de laboratório) interfiram na conexão do host Arch Linux.

```bash
# Cria diretório do projeto e inicia container com VPN isolada
mkdir -p ~/Workspaces/htb-lab && cd ~/Workspaces/htb-lab

# Com arquivo .ovpn (sem senha)
exegol start htb-lab full -cwd --network docker --vpn ~/vpn/htb.ovpn

# Com arquivo .ovpn + arquivo de credenciais (usuário na linha 1, senha na linha 2)
exegol start corp-pentest full -cwd --network docker \
  --vpn ~/vpn/cliente.ovpn \
  --vpn-auth ~/vpn/credenciais.txt
```

#### Validando o Túnel VPN Dentro do Exegol
Dentro do shell do container (`htb-lab`), confirme que o tráfego está passando pelo túnel enquanto o host permanece intacto:

```bash
# Verifica se a interface tun0 subiu no container
ip a show tun0

# Confirma o IP externo de saída do container
curl -s [https://ifconfig.me](https://ifconfig.me)
```

---

## 🔗 Integração Entre KVM, Exegol e Host

| Fluxo | Como Funciona |
| :--- | :--- |
| **Compartilhamento de Arquivos (Exegol)** | A flag `-cwd` (ou `-w /caminho/pasta`) monta a pasta do Arch Linux diretamente em `/workspace` dentro do container. Tudo que for salvo em `/workspace` persiste no host mesmo se o container for removido. |
| **Exegol $\leftrightarrow$ Kali VM (KVM)** | No container sem VPN (`--network host`), basta apontar suas ferramentas (Nmap, NetExec, Ligolo-ng) para o IP da VM na sub-rede `192.168.122.0/24` (`virbr0`). |
| **Snapshots de Segurança (KVM)** | Antes de testar exploits instáveis ou executar binários suspeitos no Kali Linux, crie um snapshot instantâneo via terminal: `sudo virsh snapshot-create-as kali-linux pre-exploit`. |

---

## ⚡ Cheat Sheet de Comandos

| Comando | Ambiente | O que faz |
| :--- | :--- | :--- |
| `exegol info` | Exegol | Lista todas as imagens baixadas e o status dos containers. |
| `exegol start <nome> full -cwd` | Exegol | Inicia (ou cria) um container sem VPN montando a pasta atual em `/workspace`. |
| `exegol start <nome> full -cwd --network docker --vpn <arq.ovpn>` | Exegol | Inicia um container com túnel VPN isolado da rede do host. |
| `exegol stop <nome>` | Exegol | Para um container em execução sem perder os arquivos salvos. |
| `exegol remove <nome>` | Exegol | Remove um container descartável (mantendo os dados em `/workspace`). |
| `exegol update full` | Exegol | Atualiza a imagem Exegol e todas as ferramentas internas. |
| `sudo virsh list --all` | QEMU/KVM | Lista todas as máquinas virtuais cadastradas e seus estados. |
| `sudo virsh start kali-linux` | QEMU/KVM | Inicia a VM do Kali Linux em segundo plano sem abrir a GUI. |
| `sudo virsh snapshot-revert kali-linux <snap>` | QEMU/KVM | Restaura a VM para um ponto limpo anterior em segundos. |

---

## 🛠️ Troubleshooting

| Problema | Causa Provável | Solução |
| :--- | :--- | :--- |
| `error: Failed to start network default` no `virsh` | Conflito entre `iptables` legado e `nftables` no Arch Linux | Adicione `firewall_backend = "nftables"` em `/etc/libvirt/network.conf` e reinicie `libvirtd` |
| `Permission denied` ao acessar `/dev/kvm` ou abrir `virt-manager` | Usuário ainda não carregou os grupos `libvirt` e `kvm` | Verifique com `groups`; se não aparecerem, encerre a sessão do Hyprland e faça login novamente |
| Ferramenta gráfica (BurpSuite/Firefox) não abre no Exegol | Servidor Xwayland recusando conexões do usuário `root` do container | Execute `xhost +si:localuser:root` no host Arch Linux antes de iniciar o app |
| VPN dentro do Exegol derruba a internet ou o Tailscale do host | Container iniciado em `--network host` sobrescrevendo rotas do kernel | Recrie o container adicionando `--network docker` para isolar a tabela de rotas da VPN |
| Erro `tun0` não encontrado ao iniciar Exegol com `--vpn` | Módulo `tun` não carregado no kernel do host Arch Linux | Execute `sudo modprobe tun` (ou reinicie o host após uma atualização de kernel do Arch) |
