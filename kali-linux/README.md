# 🛡️ Setup de Ambiente de Cibersegurança — Kali Linux (VM)

Documentação completa de arquitetura, instalação, otimização, blindagem de rede e ciclo de vida de máquinas virtuais (Snapshots e Clones Descartáveis) para auditoria de segurança, pentest e laboratórios isolados.

---

## 📑 Índice

- [Visão Geral da Arquitetura](#-visão-geral-da-arquitetura)
- [Instalação no Linux (QEMU/KVM + virt-manager)](#-instalação-no-linux-qemukvm--virt-manager)
- [Instalação no Windows (VirtualBox e VMware)](#-instalação-no-windows-virtualbox-e-vmware)
- [Configuração Completa Pós-Instalação](#-configuração-completa-pós-instalação)
- [Blindagem e Isolamento de Segurança (3 Camadas)](#-blindagem-e-isolamento-de-segurança-3-camadas)
- [Snapshots e Clones Descartáveis (Fluxo Profissional)](#-snapshots-e-clones-descartáveis-fluxo-profissional)

---

## 🧭 Visão Geral da Arquitetura

O ambiente foi projetado para rodar o **Kali Linux** com desempenho próximo ao nativo (virtualização por hardware KVM/Hypervisor) mantendo isolamento rigoroso entre:
1. **O ambiente ofensivo (Kali Linux)**;
2. **O sistema operacional hospedeiro (Host pessoal)**;
3. **A rede física local (LAN / Roteador doméstico)**;
4. **Máquinas virtuais alvo (Laboratórios vulneráveis)**.

```text
[ Internet (WAN) ]
       ▲
       │ (Acesso liberado apenas para o Kali)
┌──────┴──────────────────────────────────────────────────────────┐
│ Host (Arch Linux / Windows)                                     │
│  ├── Rede Doméstica (192.168.0.0/16) ◄── [ BLOQUEADA via NAT ]  │
│  └── Ponte Virtual Isolada (virbr0 - 192.168.122.0/24)          │
│       ├── 🖥️ VM Kali Linux (192.168.122.x) ──► WAN + Lab        │
│       └── 🎯 VM Alvo Vulnerável (192.168.122.50) ──► Apenas Lab │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🐧 Instalação no Linux (QEMU/KVM + virt-manager)

### 1. Instalar pacotes de virtualização e rede

No **Arch Linux**:

```bash
sudo pacman -S --needed qemu-desktop libvirt virt-manager dnsmasq iptables-nft bridge-utils virtiofsd p7zip nftables
```

*(Nota: Caso o `pacman` pergunte se deseja substituir o `iptables` legado pelo `iptables-nft`, confirme com `S`.)*

### 2. Configurar e iniciar o serviço `libvirtd`

Para evitar conflitos de regras de firewall entre o `libvirt` e containers Docker no host, defina o backend para `nftables` antes de subir a rede virtual:

```bash
echo 'firewall_backend = "nftables"' | sudo tee -a /etc/libvirt/network.conf
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt $USER
```

Ative a rede virtual `default` (NAT) e configure a inicialização automática no boot:

```bash
sudo virsh net-start default
sudo virsh net-autostart default
```

> **⚠️ Troubleshooting no Arch Linux:** Se ocorrer o erro `Falha ao criar ponte virbr0: Pacote não instalado` mesmo com o `dnsmasq` instalado, significa que o kernel foi atualizado sem reinicialização (`modprobe bridge` falhará). Reinicie o computador (`reboot`) para carregar os módulos do kernel atual.

### 3. Baixar e extrair a imagem pré-construída QEMU

1. Acesse a página oficial de downloads do Kali Linux (`https://www.kali.org/get-kali/#kali-virtual-machines`) e baixe o pacote **QEMU (64-bit)** (ex.: `kali-linux-2026.3-qemu-amd64.7z`).
2. Extraia o arquivo compactado para gerar a imagem de disco `.qcow2` (não deixe espaço após a flag `-o`):

```bash
mkdir -p ~/VMs/kali
7z x ~/Downloads/kali-linux-2026.3-qemu-amd64.7z -o~/VMs/kali/
```

### 4. Importar a VM no `virt-manager`

1. Abra o **Gerenciador de Máquinas Virtuais (`virt-manager`)** e clique em **Criar uma nova máquina virtual**.
2. Selecione a terceira opção: **Importar imagem de disco existente** e clique em **Avançar**.
3. Clique em **Navegar...** → **Navegar localmente** e selecione o arquivo `.qcow2` extraído em `~/VMs/kali/`.
4. No campo **Escolha o sistema operacional que você está instalando**, pesquise e selecione **`Debian Testing`** (ou `Debian 13` / `Debian 12`, caso *Testing* não esteja listado). Clique em **Avançar**.
5. Defina os recursos de hardware:
   - **Memória RAM:** `4096` MiB (mínimo recomendado) ou `8192` MiB (ideal para Burp Suite, navegadores e múltiplas ferramentas).
   - **CPUs:** `2` a `4` núcleos.
6. Dê um nome à VM (ex.: `Kali-Linux`), abra a aba **Seleção de rede**, confirme que **`Rede virtual 'default': NAT`** está selecionada e clique em **Concluir**.

- **Credenciais padrão de primeiro acesso:** Usuário `kali` | Senha `kali`.

---

## 🪟 Instalação no Windows (VirtualBox e VMware)

### Pré-requisitos no Windows
- Habilitar a virtualização por hardware na BIOS/UEFI (**Intel VT-x** ou **AMD-V**).
- Instalar o **7-Zip** para extrair os arquivos `.7z` oficiais do Kali.

### Opção A: Oracle VirtualBox

1. Baixe a imagem pré-construída **VirtualBox (64-bit)** em `https://www.kali.org/get-kali/#kali-virtual-machines`.
2. Extraia o arquivo `.7z` para uma pasta dedicada (ex.: `C:\VMs\Kali\`). Serão extraídos dois arquivos: `.vbox` e `.vdi`.
3. Abra o **VirtualBox**, clique em **Máquina** → **Acrescentar...** (`Ctrl + A`) e selecione o arquivo `.vbox`.
4. Antes de iniciar, abra **Configurações** da VM:
   - **Sistema → Processador:** Defina `2` a `4` CPUs e marque *Habilitar PAE/NX*.
   - **Monitor → Tela:** Aumente a Memória de Vídeo para `128 MB`, selecione o controlador gráfico **`VMSVGA`** e marque *Habilitar Aceleração 3D*.
   - **Rede → Adaptador 1:** Confirme o modo **`NAT`**.
   - **Pastas Compartilhadas:** Adicione uma pasta local (ex.: `C:\Users\SeuUsuario\kali-share`), marque **Montar Automaticamente** e defina o ponto de montagem como `/mnt/host`.
5. Inicie a VM e entre com `kali` / `kali`.

### Opção B: VMware Workstation Pro

1. Baixe a imagem pré-construída **VMware (64-bit)** em `https://www.kali.org/get-kali/#kali-virtual-machines`.
2. Extraia o arquivo `.7z` para `C:\VMs\Kali\`.
3. Abra o **VMware Workstation**, vá em **File → Open** (`Ctrl + O`) e selecione o arquivo `.vmx`.
4. Ajuste em **Edit virtual machine settings**:
   - **Memory:** `4 GB` ou `8 GB`.
   - **Processors:** `2` a `4` cores.
   - **Network Adapter:** **`NAT`**.
   - **Options → Shared Folders:** Selecione *Always enabled* e aponte para sua pasta de troca no Windows.
5. Inicie a VM. Na janela de aviso sobre a origem da máquina virtual, clique em **"I Copied It"**.

---

## ⚙️ Configuração Completa Pós-Instalação

Execute os passos abaixo dentro do terminal do Kali Linux logo após o primeiro login.

### 1. Alterar senha padrão e atualizar o sistema

```bash
passwd
sudo apt update && sudo apt full-upgrade -y
```

### 2. Configurar teclado ABNT2 (Português Brasil)

Para aplicar imediatamente na sessão atual:

```bash
setxkbmap -model abnt2 -layout br
```

Para tornar permanente na interface gráfica (XFCE):
- Vá em **Menu do Kali → Settings → Keyboard → Layout**, desmarque *Use system defaults*, clique em **Add** e selecione **Portuguese (Brazil)**.

### 3. Corrigir resolução de tela, bordas pretas e desalinhamento do mouse

#### No `virt-manager` (Linux):
1. Na barra superior da janela da VM, configure:
   - **Exibir → Dimensionar exibição → `Nunca`** (evita distorção e desalinhamento de clique do cursor).
   - **Exibir → Redimensionar tela → `Redimensionar automaticamente a VM com a janela`**.
2. Instale os agentes de integração gráfica e guest:

```bash
sudo apt install -y spice-vdagent qemu-guest-agent
```

3. Force a tela de login (LightDM) e a área de trabalho a iniciarem sempre na resolução nativa (ex.: `1920x1080`) desde o boot:

```bash
printf '#!/bin/sh\nxrandr --output Virtual-1 --mode 1920x1080\n' | sudo tee /usr/local/bin/set-res.sh
sudo chmod +x /usr/local/bin/set-res.sh
sudo sed -i 's|^#display-setup-script=.*|display-setup-script=/usr/local/bin/set-res.sh|' /etc/lightdm/lightdm.conf
```

*(Caso o cursor desalinhe após alterar a resolução manualmente em gerenciadores Wayland/Tiling, reinicie o agente de sessão com `killall spice-vdagent 2>/dev/null; spice-vdagent &`.)*

#### No VirtualBox / VMware (Windows):

```bash
# VirtualBox:
sudo apt install -y virtualbox-guest-x11

# VMware:
sudo apt install -y open-vm-tools-desktop
```

### 4. Validar conectividade de rede (`eth0`)

A rede NAT entrega a internet do host como uma interface Ethernet virtual (`eth0`). Valide o IP e o acesso externo:

```bash
ip -br a
ping -c 3 1.1.1.1
```

Caso `eth0` suba sem endereço IPv4, force a renovação DHCP e o gerenciamento pelo `NetworkManager`:

```bash
sudo dhclient -v eth0
sudo nmcli device set eth0 managed yes
sudo nmcli device connect eth0
```

### 5. Configurar pasta compartilhada via `virtiofs` (Host Linux ↔ Kali)

1. Crie a pasta de troca no **Host Arch Linux**:
   ```bash
   mkdir -p ~/kali-share
   ```
2. Com a VM **desligada**, abra os detalhes de hardware no `virt-manager` (ícone de lâmpada):
   - Vá em **Memória**, marque **`Habilitar memória compartilhada`** e clique em **Aplicar**.
   - Clique em **Adicionar hardware → Sistema de arquivos**:
     - **Driver:** `virtiofs`
     - **Caminho de origem:** `/home/SEU_USUARIO/kali-share`
     - **Caminho de destino:** `hostshare`
   - Clique em **Concluir** e inicie o Kali.
3. Dentro do **Kali Linux**, monte a pasta e salve no `/etc/fstab` para montar automaticamente em todo boot:
   ```bash
   sudo mkdir -p /mnt/host
   sudo mount -t virtiofs hostshare /mnt/host
   echo "hostshare /mnt/host virtiofs defaults,_netdev 0 0" | sudo tee -a /etc/fstab
   ```

---

## 🔒 Blindagem e Isolamento de Segurança (3 Camadas)

### Camada 1 — Segurança Interna do Kali Linux

1. **Ativar firewall de entrada (`ufw`):** Bloqueia qualquer conexão externa não solicitada para dentro da VM. Libere portas apenas pontualmente durante testes de *reverse shell* ou servidores HTTP temporários.
   ```bash
   sudo apt install -y ufw
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw enable
   ```
2. **Desativar serviços desnecessários no boot:**
   ```bash
   sudo systemctl disable --now ssh apache2 postgresql 2>/dev/null
   ```
3. **Isolamento de identidade:** Nunca faça login em contas pessoais (e-mail, GitHub, bancos, redes sociais) nos navegadores dentro do Kali. Utilize perfis separados para laboratórios e pesquisas OSINT.

### Camada 2 — Isolamento entre a VM e o Computador Pessoal (Host)

1. **Quarentena da pasta compartilhada:**
   - **Nunca execute binários, scripts ou documentos suspeitos** de dentro da pasta compartilhada pelo sistema host.
   - Ao analisar malwares, exploits desconhecidos ou payloads não auditados dentro do Kali, **desmonte a pasta compartilhada antes** de iniciar o teste:
```bash
sudo umount /mnt/host
```
   - Caso precise apenas enviar ferramentas do host para o Kali sem risco de escrita reversa, adicione a opção `ro` (*read-only*) no `/etc/fstab` ou marque *Exportar como montagem somente leitura* no hardware da VM.
2. **Higiene da área de transferência:** Evite copiar textos ou links suspeitos de dentro da VM para o navegador do host. Cole primeiro em um editor de texto puro (`nano`/`vim`).

### Camada 3 — Isolamento da Rede Local (LAN)

Por padrão, o modo NAT permite que a VM acesse a internet **e também enxergue dispositivos da sua rede doméstica** (roteador, celulares, outros PCs). Para bloquear o tráfego do Kali para a sua rede física mantendo apenas acesso à internet e à sub-rede do laboratório (`192.168.122.0/24`), aplique no **Host Arch Linux**:

```bash
sudo nft add table inet kali_isolation
sudo nft add chain inet kali_isolation forward '{ type filter hook forward priority -10; policy accept; }'
sudo nft add rule inet kali_isolation forward iifname "virbr0" ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } ip daddr != 192.168.122.0/24 drop
sudo nft list table inet kali_isolation | sudo tee -a /etc/nftables.conf
sudo systemctl enable --now nftables
```

> **Validação:** Dentro do Kali, o comando `ping -c 2 192.168.1.1` (IP do seu roteador) deve retornar `100% packet loss`, enquanto `ping -c 2 1.1.1.1` responde normalmente.

### Bônus — Isolamento de VMs Alvo Vulneráveis na Mesma Rede NAT

Ao importar máquinas vulneráveis (como Metasploitable ou VulnHub) na rede `default`:
1. Nunca utilize modo *Bridge* ou *Macvtap*.
2. Fixe um IP estático para o alvo e bloqueie a saída dele para a internet (WAN) no host:

```bash
# 1. Reservar IP 192.168.122.50 para a VM alvo
MAC_ALVO=$(sudo virsh domiflist NOME_DA_VM_ALVO | awk '/default/ {print $5}')
sudo virsh net-update default add ip-dhcp-host "<host mac='$MAC_ALVO' ip='192.168.122.50'/>" --live --config

# 2. Bloquear saída para internet apenas para a VM alvo
sudo nft insert rule inet kali_isolation forward iifname "virbr0" ip saddr 192.168.122.50 oifname != "virbr0" drop
sudo nft list table inet kali_isolation | sudo tee -a /etc/nftables.conf
```

---

## 📸 Snapshots e Clones Descartáveis (Fluxo Profissional)

Em ambientes profissionais de segurança ofensiva, não se utiliza uma única máquina virtual mutável para todas as atividades. Misturar ferramentas experimentais, dependências quebradas e dados de diferentes auditorias compromete a estabilidade e a confidencialidade dos testes.

### Estratégia de Ciclo de Vida

| Tipo de Instância | Finalidade | Política de Uso |
| :--- | :--- | :--- |
| **VM Base (`Golden Image`)** | Imagem limpa, atualizada, com resolução, firewall e ferramentas essenciais configuradas. | Mantida intacta via Snapshot `base-limpa`. Usada para estudos diários e plataformas controladas (HTB/THM). |
| **Clones por Projeto** | Auditorias específicas, pentests de clientes ou relatórios isolados. | Criados a partir da VM Base; mantêm evidências, hashes e históricos separados. Excluídos após a entrega. |
| **Clones Descartáveis** | Testes de exploits recém-lançados, scripts não auditados do GitHub ou análise de arquivos suspeitos. | Executados sem pasta compartilhada montada e destruídos imediatamente após o teste. |

### 1. Criar o Snapshot Base Limpo (`base-limpa`)

> **Importante:** Crie snapshots e clones sempre com a máquina virtual **completamente desligada** (`sudo poweroff`) para evitar corrupção de disco e contornar limitações de snapshot em tempo real com `virtiofs`.

1. Desligue o Kali Linux (`sudo poweroff`) e aguarde o status mudar para **Desligado** no `virt-manager`.
2. Abra a janela da VM e clique no ícone **Gerenciar snapshots da VM** na barra superior (ao lado do ícone de lâmpada).
3. Clique no botão **`+`** (Criar novo snapshot).
4. Nomeie como **`base-limpa`**, descreva as configurações aplicadas e clique em **Concluir**.

### 2. Gerar Clones Descartáveis no `virt-manager`

1. Com a VM Base desligada, clique com o botão direito sobre ela na lista principal do `virt-manager` e selecione **Clonar**.
2. Defina um nome descritivo (ex.: `kali-auditoria-web` ou `kali-teste-exploit`).
3. Na seção **Armazenamento**, certifique-se de que a opção **`Clonar este disco`** está selecionada *(nunca use "Compartilhar disco", para não alterar o `.qcow2` da matriz)*.
4. Clique em **Clonar**. O hypervisor gerará automaticamente um novo disco `.qcow2` e um novo endereço MAC para evitar conflitos na rede NAT.

### 3. Restaurar Estado ou Descartar Clones

- **Restaurar a VM Base:** Desligue a VM, abra **Gerenciar snapshots da VM**, selecione `base-limpa` e clique no ícone **Executar snapshot** (seta circular). O sistema retorna ao estado original em segundos.
- **Remover Clone Descartável:** Após salvar os relatórios desejados, desligue o clone, clique com o botão direito sobre ele no `virt-manager` → **Excluir**, marque **`Excluir arquivos de armazenamento associados`** e confirme para liberar todo o espaço em disco.
