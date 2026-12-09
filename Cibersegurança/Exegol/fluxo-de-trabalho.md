# Exegol & QEMU/KVM — Arquitetura e Fluxo de Trabalho Diário

A combinação entre **Exegol (Docker)** e **QEMU/KVM (`virt-manager`)** no Arch Linux estrutura a estação de trabalho em camadas: tarefas de rede, OSINT, Threat Intelligence e triagem estática rodam com velocidade nativa em containers descartáveis, enquanto análises que exigem isolamento de kernel ou hardware dedicado ficam confinadas em máquinas virtuais com *snapshots*.

```text
┌─────────────────────────────────────────────────────────────────────────┐
│                         HOST: ARCH LINUX                                │
│  ~/.exegol/my-resources  ──(montado em /opt/my-resources)──┐            │
│  ~/.exegol/workspaces/geral  ◄─────────────────────────┐   │            │
│  ~/.exegol/workspaces/labs   ◄─────────────────────┐   │   │            │
├─────────────────────────────┬──────────────────────┼───┼───┼────────────┤
│   EXEGOL: geral (Sem VPN)   │ EXEGOL: labs (VPN)   │   │   │ QEMU/KVM   │
│   Rede: Host (--net=host)   │ Rede: Túnel (tun0)   │   │   │            │
│   • OSINT & Threat Intel    │ • Hack The Box       │   │   │ • VM Kali  │
│   • Triagem Estática (DFIR) │ • TryHackMe          │   │   │ • VMs Alvo │
│   • Ataque a VMs Locais     │ • Labs AD / Privados │   │   │            │
└──────────────┬──────────────┴──────────┬───────────┴───┴───┴─────┬──────┘
               │                         │                         │
               ▼                         ▼                         ▼
      Internet / virbr0         VPN Privada (tun0)        Redes Virtuais:
      (192.168.122.0/24)                                  • default (NAT)
                                                          • malware-lab (Isolada)
```

---

## 1. Papel Individual de Cada Ambiente

### 1.1. Container `geral` (Sem VPN — Rede Direta do Host)
Iniciado via `exegol start geral`, compartilha a pilha de rede do Arch Linux (`--net=host`), subindo instantaneamente sem sobrecarga de túneis externos.
* **OSINT e Reconhecimento Passivo:** Enumeração de subdomínios (`subfinder`, `crt.sh`), consultas WHOIS/DNS e coleta pública na velocidade máxima da conexão.
* **Threat Intelligence:** Enriquecimento de IoCs (Shodan InternetDB, RIPEstat, IPinfo, VirusTotal API) sem bloqueios ou *rate-limits* comuns em IPs compartilhados de VPN.
* **DFIR e Triagem Estática:** Execução do fluxo `triagem-forense`, análise de capturas `.pcap` com `tshark`, extração com `binwalk`/`olevba` e varreduras YARA.
* **Auditoria Web Local e VMs:** Testes contra aplicações rodando em `localhost` ou máquinas vulneráveis hospedadas no QEMU/KVM (`192.168.122.x`).

### 1.2. Container `labs` (Com VPN Isolada — Interface `tun0`)
Iniciado via `exegol start labs`, mantém o túnel OpenVPN encapsulado exclusivamente dentro do container.
* **Plataformas de Treino (HTB, TryHackMe, VulnLab):** Conecta o `.ovpn` do laboratório sem alterar rotas de internet do Arch Linux nem expor serviços locais do host à sub-rede de treino.
* **Laboratórios de Active Directory:** Execução de ferramentas sensíveis à interface de rede (`NetExec`, `Impacket`, `BloodHound`, `Responder`) diretamente sobre `tun0`.
* **Auditorias Remotas Segregadas:** Isola logs, credenciais e capturas em `~/.exegol/workspaces/labs`.

### 1.3. VM Kali Linux no QEMU/KVM (`virt-manager`)
Máquina virtual completa com kernel próprio, reservada para cenários em que um container não oferece barreira suficiente ou recursos gráficos completos.
* **Análise Dinâmica de Malware e Artefatos Suspeitos:** Execução controlada de binários, scripts ofuscados ou documentos suspeitos com reversão imediata via *snapshot*.
* **Auditoria Wireless (*USB Passthrough*):** Repasse direto de adaptadores Wi-Fi USB físicos para a VM sem interferir nas interfaces de rede do Arch Linux.
* **Exploits de Kernel e Estudos Guiados:** Testes de baixo nível que podem causar *kernel panic* ou laboratórios que dependem especificamente do ambiente gráfico XFCE do Kali.

---

## 2. Configuração da Rede Isolada (`malware-lab`) no QEMU/KVM

Para executar amostras suspeitas na VM do Kali sem risco de comunicação com a internet ou com a rede local do host, utiliza-se uma rede virtual isolada (`virbr-lab`) sem encaminhamento externo (`<forward/>`).

### 2.1. Definir e ativar a rede `malware-lab`
No terminal do Arch Linux (fora dos containers):

```bash
cat << 'EOF' > /tmp/malware-lab.xml
<network>
  <name>malware-lab</name>
  <bridge name='virbr-lab' stp='on' delay='0'/>
  <ip address='10.99.99.1' netmask='255.255.255.0'>
    <dhcp>
      <range start='10.99.99.10' end='10.99.99.250'/>
    </dhcp>
  </ip>
</network>
EOF

sudo virsh net-define /tmp/malware-lab.xml
sudo virsh net-autostart malware-lab
sudo virsh net-start malware-lab
rm -f /tmp/malware-lab.xml
```

### 2.2. Bloquear conexões da VM para o host (`10.99.99.1`)
Impede que um artefato dentro da rede isolada tente explorar portas abertas no próprio Arch Linux:

```bash
sudo iptables -I INPUT -i virbr-lab -m state --state NEW -j DROP
```

### 2.3. Travas de segurança na VM (`virt-manager`)
Antes de iniciar uma análise isolada:
1. **Rede (NIC):** Altere *Network source* para `Virtual network 'malware-lab' : Isolated network` (ou desative a placa de rede para isolamento 100% offline).
2. **Clipboard e Pastas:** Remova qualquer compartilhamento de pastas (`virtiofs`/`9p`) e desative o compartilhamento bidirecional de área de transferência.
3. **Snapshot Base:** Salve o snapshot `base-limpa` no `virt-manager` antes de transferir qualquer amostra.

### 2.4. Transferência segura de amostras via ISO somente leitura
Para levar um arquivo de `~/.exegol/workspaces/geral/` até a VM isolada sem habilitar rede nem pastas compartilhadas:

```bash
sudo pacman -S --needed libisoburn
xorriso -as mkisofs -r -J -o /tmp/amostra_isolada.iso ~/.exegol/workspaces/geral/pasta_da_amostra/
```

No `virt-manager`, anexe `/tmp/amostra_isolada.iso` como **CDROM device** na VM. Ao concluir a análise, restaure o snapshot `base-limpa` e apague o arquivo `.iso` temporário.

---

## 3. Fluxos de Trabalho Combinados (Uso em Conjunto)

### Fluxo 1: Laboratório Local (`Exegol geral` + `VMs Alvo no QEMU/KVM`)
Em vez de rodar duas máquinas virtuais simultâneas (uma atacante e outra alvo), sobe-se apenas a VM alvo (Metasploitable, VulnHub ou Windows Server) na rede `default` (`192.168.122.x`).
1. Inicie a VM alvo no `virt-manager` e anote o IP atribuído na faixa `192.168.122.x`.
2. Abra o container `exegol start geral` no terminal.
3. Execute toda a enumeração e exploração diretamente pelo Exegol com desempenho nativo e baixo consumo de RAM.

### Fluxo 2: Pipeline Completo de DFIR (`Exegol` + `triagem-forense` + `VM Kali Isolada`)
Quando um artefato suspeito é obtido durante uma investigação ou laboratório:
1. **Coleta:** Salve o arquivo no `/workspace` do container ativo.
2. **Triagem Estática (`Exegol geral`):** Execute `triagem-forense /workspace/amostra.bin` para gerar hashes, consultar o `SHA256` no VirusTotal (sem vazar o arquivo), rodar regras YARA e extrair strings/metadados/macros.
3. **Análise Dinâmica (`VM Kali` na rede `malware-lab`):** Caso o relatório estático indique ofuscação pesada ou necessidade de execução, empacote o arquivo em `.iso`, monte na VM isolada, observe o comportamento e reverta o snapshot `base-limpa`.

### Fluxo 3: Operação Paralela Sem Conflito de Rotas (`Exegol labs` + `Exegol geral`)
Durante sessões longas em plataformas de treino ou auditorias via VPN:
* **Terminal 1 (`exegol start labs`):** Mantém varreduras demoradas (`nmap`, enumeração SMB/LDAP) rodando exclusivamente dentro do túnel `tun0`.
* **Terminal 2 (`exegol start geral`):** Realiza buscas OSINT, consultas de CVEs/Threat Intel e downloads de repositórios na velocidade real da internet do host, sem sofrer latência ou bloqueios da VPN.

---

## 4. Rotina Diária e Higiene Operacional

* **Organização por Alvo:** Ao iniciar qualquer atividade dentro do Exegol, use a função `target <nome-do-alvo>` para criar e acessar `/workspace/<nome-do-alvo>`, mantendo relatórios e capturas separados.
* **Automação no Arsenal:** Abra `arsenal` e defina as variáveis do contexto atual (`>set ip=...`, `>set domain=...`, `>set file=...`) para preencher automaticamente todas as cheatsheets de OSINT, Threat Intel, DFIR e Vulnerabilidades.
* **Gestão de Recursos:** Containers Exegol ociosos consomem memória mínima e podem permanecer ativos entre tarefas (`exegol stop labs` ao encerrar o dia); já as VMs no `virt-manager` devem ser desligadas ou revertidas ao final do uso para liberar os 4 GB a 8 GB de RAM alocados.

## 5. Exemplos Práticos de Ponta a Ponta (Dia a Dia)

Abaixo estão dois fluxos completos demonstrando como os containers (`geral` e `labs`), as automações do `my-resources` e a VM isolada no QEMU/KVM operam juntos em cenários reais de estudo e investigação.

---

### Cenário 1: Investigação Completa de Artefato Suspeito (DFIR + Threat Intel + VM Isolada)

**Contexto:** Você recebeu ou coletou um documento/script suspeito (`fatura_pendente.docm` ou `update.ps1`) e precisa descobrir se é malicioso, identificar sua infraestrutura de Comando e Controle (C2) e observá-lo em execução sem comprometer o Arch Linux.

#### Fase 1 — Preparação e Triagem Estática (`Exegol geral`)
Como essa etapa exige consultas rápidas a APIs externas (VirusTotal, Shodan, RIPEstat) e não precisa de VPN de laboratório, utiliza-se o container `geral`:

```bash
# 1. No terminal do Arch Linux, mova a amostra para o workspace compartilhado
mkdir -p ~/.exegol/workspaces/geral/caso-phishing
cp ~/Downloads/amostra_suspeita.bin ~/.exegol/workspaces/geral/caso-phishing/

# 2. Entre no container sem VPN e acesse a pasta do caso
exegol start geral
cd /workspace/caso-phishing

# 3. Execute o pipeline automatizado de triagem estática
triagem-forense amostra_suspeita.bin
```

**O que observar no relatório gerado (`relatorio_triagem.md`):**
* **Hashes & VirusTotal:** Confirma se o `SHA256` já possui detecções conhecidas sem ter feito upload do arquivo.
* **Detecções YARA:** Verifica se disparou regras como `Suspicious_PowerShell_Execution` ou `Suspicious_Office_Macro_Dropper`.
* **Strings & Olevba:** Extrai URLs, endereços IP embutidos e macros ofuscadas (`olevba_analysis.txt`).

#### Fase 2 — Enriquecimento de Threat Intelligence (`Arsenal` no `Exegol geral`)
Suponha que a triagem estática revelou um IP suspeito (`198.51.100.42`) nas strings do artefato. Sem sair do container `geral`, utilize o menu interativo **Arsenal** para investigar a infraestrutura por trás desse IP:

```bash
# Abra o menu interativo
arsenal
```
1. Dentro do Arsenal, defina o alvo global: `>set ip=198.51.100.42`
2. Busque por `shodan` e execute **Shodan InternetDB** para ver portas abertas e CVEs associados ao servidor C2 sem gastar créditos de API.
3. Busque por `ripestat` e execute **RIPEstat** para identificar o ASN, bloco BGP e provedor de hospedagem do atacante.
4. Salve as evidências coletadas na pasta `/workspace/caso-phishing/`.

#### Fase 3 — Análise Dinâmica em Ambiente Confinado (`VM Kali` na rede `malware-lab`)
Caso o artefato esteja fortemente ofuscado e exija execução controlada para observar chamadas de rede ou arquivos criados em disco:

```bash
# 1. Saia ou abra outro terminal no Arch Linux (fora do container)
# Empacote a amostra em uma imagem ISO somente leitura
xorriso -as mkisofs -r -J -o /tmp/amostra_isolada.iso ~/.exegol/workspaces/geral/caso-phishing/
```

1. Abra o **`virt-manager`** e confirme na configuração da **VM Kali**:
   * **Rede (NIC):** Conectada à rede isolada **`malware-lab`** (`virbr-lab`, sem acesso à internet e bloqueada no `iptables` contra o host).
   * **Snapshot:** Restaure o estado **`base-limpa`** antes de iniciar.
2. Em **Hardware Details → Add Hardware → Storage**, anexe `/tmp/amostra_isolada.iso` como **CDROM device** e inicie a VM.
3. Dentro da VM isolada, inicie uma captura de pacotes (`sudo tcpdump -i eth0 -w /tmp/captura_dinamica.pcap &`), monte o CD-ROM (`sudo mount /dev/sr0 /mnt`) e execute/depure a amostra observando tentativas de conexão DNS/HTTP.
4. **Encerramento e Higiene:**
   * Desligue a VM Kali e reverta imediatamente para o snapshot **`base-limpa`**.
   * Remova o arquivo temporário no Arch Linux (`rm -f /tmp/amostra_isolada.iso`).
   * Feche o container (`exegol stop geral`).

---

### Cenário 2: Pentest em Laboratório Privado + Análise Paralela de Evidências (`labs` + `geral`)

**Contexto:** Você está resolvendo uma máquina no Hack The Box / TryHackMe (via VPN), obtém acesso inicial e encontra uma captura de rede (`backup_interno.pcap`) e um binário desconhecido (`/opt/svc_helper`) dentro do servidor comprometido.

#### Terminal 1 — Infiltração e Enumeração na Rede Privada (`Exegol labs`)
Toda a comunicação com a máquina alvo ocorre isolada dentro do túnel `tun0`:

```bash
# 1. Inicie o container com VPN e valide o túnel
exegol start labs
ip a show tun0

# 2. Crie e acesse a pasta dedicada ao alvo usando a função personalizada
target htb-alvo01

# 3. Rode a varredura inicial usando o alias configurado
nmap-fast 10.10.10.15

# 4. Utilize o Arsenal para enumeração web/serviços
arsenal
# >set ip=10.10.10.15
# Selecione FFUF ou Nuclei para mapear diretórios e CVEs
```

Após explorar uma vulnerabilidade web e obter execução de comandos, prepare o recebimento da shell reversa no mesmo terminal usando sua função `rev`:

```bash
# Inicia listener Netcat com rlwrap na porta 4444
rev 4444
```

Com a shell estabilizada na máquina alvo, você localiza `backup_interno.pcap` e `svc_helper`, transferindo ambos para `/workspace/htb-alvo01/` (que aparece instantaneamente no host em `~/.exegol/workspaces/labs/htb-alvo01/`).

#### Terminal 2 — Triagem Forense Paralela sem Interferência de VPN (`Exegol geral`)
Enquanto o **Terminal 1** permanece conectado à VPN do laboratório, abra um segundo terminal no Arch Linux e copie os artefatos coletados para o workspace do `geral` para analisá-los com acesso livre à internet e APIs de Threat Intelligence:

```bash
# 1. No Arch Linux, copie os artefatos coletados do workspace 'labs' para o 'geral'
mkdir -p ~/.exegol/workspaces/geral/evidencias-htb01
cp ~/.exegol/workspaces/labs/htb-alvo01/{backup_interno.pcap,svc_helper} ~/.exegol/workspaces/geral/evidencias-htb01/

# 2. Entre no container sem VPN
exegol start geral
cd /workspace/evidencias-htb01

# 3. Rode a triagem automatizada no binário extraído
triagem-forense svc_helper
```

Em seguida, abra o **Arsenal** no `geral` para extrair credenciais ou requisições HTTP/DNS da captura `.pcap` usando suas cheatsheets de DFIR:

```bash
arsenal
# >set pcap_file=/workspace/evidencias-htb01/backup_interno.pcap
# Execute "Tshark - Extrair Consultas DNS e Requisições HTTP de PCAP"
```

#### Encerramento da Sessão Diária
Com a credencial ou chave descoberta no `.pcap` validada no **Terminal 1 (`labs`)** e a máquina concluída:

```bash
# No terminal do Arch Linux, encerre os containers ativos (os arquivos em /workspace permanecem salvos)
exegol stop labs
exegol stop geral
```
