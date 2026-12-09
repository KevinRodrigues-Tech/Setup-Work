# Exegol — Guia Completo de Comandos Essenciais

Referência prática dos comandos do wrapper CLI (no Arch Linux), recursos nativos de produtividade, automações personalizadas (`my-resources`) e ferramentas principais para **OSINT, Threat Intelligence, DFIR/Forense e Análise de Vulnerabilidades**.

---

## 1. CLI do Exegol (Executados no Host / Arch Linux)

Comandos rodados no terminal do Arch Linux (fora dos containers) para criar, gerenciar e manter os ambientes.

### 1.1. Ciclo de Vida e Gerenciamento
```bash
# Listar imagens baixadas, containers criados e status atual
exegol info

# Baixar ou atualizar a imagem gratuita (Community)
exegol install free
exegol update free

# Iniciar e entrar em um container já existente
exegol start geral
exegol start labs

# Reiniciar um container (necessário após alterar variáveis de ambiente no zshrc)
exegol restart geral

# Parar um container em execução (preserva todos os arquivos de /workspace)
exegol stop labs

# Executar um comando pontual dentro do container sem abrir shell interativo
exegol exec geral "triagem-forense /workspace/amostra.bin"

# Remover um container (apaga o container, mas mantém ~/.exegol/workspaces/<nome>)
exegol remove labs
```

### 1.2. Flags Avançadas na Criação de Containers
Utilizadas na **primeira inicialização** para definir permissões, rede, volumes e interface gráfica:

```bash
# Container com VPN isolada (cria interface tun0 exclusiva)
exegol start labs free --vpn ~/Downloads/lab.ovpn

# Container com VPN que exige usuário e senha
exegol start labs free --vpn ~/Downloads/lab.ovpn --vpn-auth ~/.exegol/vpn-creds.txt

# Container com desktop gráfico completo acessível via navegador (noVNC)
exegol start web-gui free --desktop

# Container gravando automaticamente todo o histórico de terminal em /workspace/logs
exegol start auditoria free --log

# Montar uma pasta extra do Arch Linux dentro do container e injetar variável de ambiente
exegol start analise free -v ~/Downloads/evidencias:/evidencias -e VT_API_KEY="sua_chave"
```

---

## 2. Produtividade Interna e Recursos Nativos

Comandos e atalhos utilizados **dentro** dos containers (`[free] geral #` ou `[free] labs #`).

### 2.1. Arsenal (Menu Interativo de Comandos)
O **Arsenal** indexa tanto as cheatsheets nativas do Exegol quanto as personalizadas em `/opt/my-resources/setup/arsenal-cheats/`.

| Comando / Atalho | Função |
| :--- | :--- |
| `arsenal` ou `a` | Abre o buscador interativo de comandos no terminal atual. |
| `arsenal -t` | Abre o Arsenal em um painel `tmux` e envia o comando para o painel vizinho. |
| `arsenal -f` | Prefixa automaticamente os comandos gerados (ex: com `proxychains -q`). |
| `>set ip=10.10.10.5` | Define o IP global dentro do Arsenal (preenche `<ip>` em todas as cheatsheets). |
| `>set domain=alvo.com` | Define o domínio global (preenche `<domain>` em OSINT e scans web). |
| `>set file=/workspace/arq` | Define o arquivo alvo global (preenche `<file>` nas ferramentas de DFIR). |
| `>set hash=<sha256>` | Define o hash global para consultas de Threat Intelligence. |
| `>set arsenal_prefix_cmd=proxychains -q` | Configura o prefixo usado ao iniciar com `arsenal -f`. |

### 2.2. Histórico Inteligente e Diretórios Sincronizados
```bash
# Buscar comandos pré-configurados com variáveis ($TARGET, $USER,$PASS)
# Pressione Ctrl + R no terminal e digite o nome da ferramenta (ex: xfreerdp, impacket, nmap)

# Acessar a pasta sincronizada com ~/.exegol/workspaces/<container>
cd /workspace

# Acessar seus arquivos, scripts, wordlists e regras YARA compartilhados
ls -la /opt/my-resources
```

---

## 3. Comandos Personalizados (`my-resources`)

Atalhos, funções e scripts configurados no `~/.exegol/my-resources` e disponíveis globalmente em todos os containers.

```bash
# Triagem forense automatizada (Hashes, VirusTotal SHA256, YARA, Strings, ExifTool, Binwalk, Olevba)
triagem-forense /workspace/arquivo_suspeito.bin

# Criar diretório dedicado ao alvo em /workspace/<nome> e entrar nele
target empresa-alvo

# Iniciar listener Netcat com suporte a setas/histórico (rlwrap) na porta informada
rev 4444

# Atalhos de rede, navegação e Nmap salvando direto em /workspace
ws                              # Vai para /workspace
myip                            # Mostra apenas IPs ativos (eth, wlan, enp, tun)
serve                           # Sobe servidor HTTP Python na porta 8000
nmap-fast 10.10.10.15           # Scan rápido (-sC -sV -T4) salvo em /workspace/nmap_fast.txt
nmap-all 10.10.10.15            # Scan de todas as 65535 portas salvo em /workspace/nmap_allports.txt

# Rodar todas as suas regras YARA customizadas contra um arquivo ou pasta
yara -r -s /opt/my-resources/yara/index.yar /workspace/
```

---

## 4. Principais Ferramentas por Área de Atuação

### 4.1. OSINT & Reconhecimento Passivo
```bash
# Enumeração passiva de subdomínios
subfinder -d alvo.com -all -silent -o /workspace/subdomains.txt

# Consultar Certificate Transparency (crt.sh) sem necessidade de API Key
curl -s "[https://crt.sh/?q=%25.alvo.com&output=json](https://crt.sh/?q=%25.alvo.com&output=json)" | jq -r '.[].name_value' | sed 's/\*\.//g' | sort -u

# Coleta de e-mails, subdomínios e hosts em fontes públicas
theHarvester -d alvo.com -b crtsh,dnsdumpster,hackertarget,rapiddns -f /workspace/harvester

# Extração completa de metadados (autor, GPS, software, datas) de arquivos e imagens
exiftool -a -u -g1 /workspace/documento.pdf

# Consulta de registros DNS e proprietário do domínio
whois alvo.com && dig ANY alvo.com +noall +answer
```

### 4.2. Threat Intelligence (Enriquecimento de IoCs)
```bash
# Consultar portas abertas, CPEs e CVEs de um IP via Shodan InternetDB (gratuito, sem API Key)
curl -s "[https://internetdb.shodan.io/198.51.100.42](https://internetdb.shodan.io/198.51.100.42)" | jq

# Consultar ASN e bloco BGP de um IP suspeito via RIPEstat (gratuito, sem API Key)
curl -s "[https://stat.ripe.net/data/prefix-overview/data.json?resource=198.51.100.42](https://stat.ripe.net/data/prefix-overview/data.json?resource=198.51.100.42)" | jq '.data | {asns, block}'

# Consultar reputação de hash (SHA256/MD5) na API v3 do VirusTotal
curl -s --request GET --url "[https://www.virustotal.com/api/v3/files/](https://www.virustotal.com/api/v3/files/)<SHA256>" \
  --header "x-apikey: $VT_API_KEY" | jq '.data.attributes | {meaningful_name, last_analysis_stats}'
```

### 4.3. DFIR & Análise Forense
```bash
# Identificar tipo real do arquivo e gerar hashes criptográficos
file amostra.bin && md5sum amostra.bin && sha256sum amostra.bin

# Extrair strings legíveis em ASCII e UTF-16LE (binários Windows / PowerShell)
strings -n 6 amostra.bin > /workspace/strings_ascii.txt
strings -e l -n 6 amostra.bin > /workspace/strings_utf16.txt

# Analisar e extrair arquivos ou firmwares embutidos
binwalk -e -M firmware_ou_arquivo.bin -C /workspace/extraidos

# Extrair e decodificar macros VBA maliciosas de documentos Office
olevba --decode documento.docm

# Filtrar consultas DNS e requisições HTTP de uma captura de rede (.pcap)
tshark -r captura.pcap -Y "dns.flags.response == 0 || http.request" \
  -T fields -e frame.time -e ip.src -e ip.dst -e dns.qry.name -e http.host -e http.request.uri

# Extrair todos os arquivos transferidos via HTTP dentro de um .pcap
tshark -r captura.pcap --export-objects "http,/workspace/objetos_http"

# Análise de dump de memória RAM Windows com Volatility 3
vol -f memoria.raw windows.pslist
vol -f memoria.raw windows.netscan
vol -f memoria.raw windows.cmdline
```

### 4.4. Análise de Vulnerabilidades & Web
```bash
# Varredura de vulnerabilidades conhecidas (CVEs) e falhas críticas/altas com Nuclei
nuclei -u [https://alvo.com](https://alvo.com) -s critical,high,medium -o /workspace/nuclei.txt

# Fuzzing de diretórios e arquivos ocultos em aplicações web
ffuf -u [https://alvo.com/FUZZ](https://alvo.com/FUZZ) -w /usr/share/seclists/Discovery/Web-Content/common.txt -mc 200,204,301,302,307,403

# Varredura de vulnerabilidades usando scripts NSE do Nmap
nmap -sV --script vuln -p 21,22,80,443,445,3389 10.10.10.15 -oN /workspace/nmap_vuln.txt

# Auditoria completa de certificados SSL/TLS e cifras fracas
testssl.sh --warnings batch alvo.com

# Buscar exploits públicos locais no Exploit-DB por serviço ou CVE
searchsploit apache 2.4.49
```

### 4.5. Transferência de Arquivos e Pivoting
```bash
# Subir servidor HTTP rápido no container para enviar ferramentas ao alvo
python3 -m http.server 8000

# Subir servidor SMB no container para transferir arquivos com máquinas Windows
impacket-smbserver share /workspace -smb2support

# Túnel SOCKS5 reverso com Chisel (no Exegol como servidor)
chisel server -p 8080 --reverse

# Executar qualquer ferramenta através de um túnel SOCKS configurado em /etc/proxychains.conf
proxychains -q nmap -sT -Pn -p 80,445,3389 172.16.0.10
```
