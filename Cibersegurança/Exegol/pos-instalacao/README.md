# Exegol — Pós-Instalação, Automação e Customização (`my-resources`)

Toda a camada de personalização do Exegol fica centralizada no sistema hospedeiro em `~/.exegol/my-resources`, diretório que é montado automaticamente em `/opt/my-resources` dentro de todos os containers (`geral`, `labs` e futuros ambientes). Isso garante que ferramentas extras, aliases, scripts, regras YARA e cheatsheets persistam mesmo que um container seja removido ou recriado.

---

## 1. Estrutura de Diretórios e Pacotes Extras

### 1.1. Criar a árvore de diretórios no Arch Linux
Execute no terminal do sistema hospedeiro (fora dos containers):

```bash
mkdir -p ~/.exegol/my-resources/{bin,wordlists,yara,setup/zsh,setup/arsenal-cheats/{osint,threat-intel,dfir-forense,vulnerabilidades}}
```

| Caminho no Host (`~/.exegol/my-resources/...`) | Função dentro do Container (`/opt/my-resources/...`) |
| :--- | :--- |
| `bin/` | Adicionado automaticamente ao `$PATH`; scripts executáveis rodam como comandos nativos. |
| `setup/zsh/aliases` | Carregado pelo Zsh em toda abertura de terminal. |
| `setup/zsh/zshrc` | Executado ao final do carregamento do Zsh (funções e variáveis de ambiente). |
| `setup/load_user_setup.sh` | Provisionamento executado na primeira inicialização de novos containers. |
| `setup/arsenal-cheats/` | Cheatsheets indexadas automaticamente no menu interativo `arsenal`. |
| `yara/` | Repositório central de regras YARA para triagem de artefatos. |
| `wordlists/` | Dicionários personalizados compartilhados entre todos os ambientes. |

### 1.2. Provisionamento automático de ferramentas DFIR (`load_user_setup.sh`)
Para garantir que utilitários adicionais de análise forense e manipulação de JSON estejam presentes em qualquer container criado no futuro:

```bash
cat << 'EOF' > ~/.exegol/my-resources/setup/load_user_setup.sh
#!/usr/bin/env bash
apt-get update && apt-get install -y yara jq rlwrap
pipx install oletools volatility3
EOF
chmod +x ~/.exegol/my-resources/setup/load_user_setup.sh
```

*(Para aplicar em containers já existentes antes da criação desse script, execute `/opt/my-resources/setup/load_user_setup.sh` uma única vez dentro deles).*

---

## 2. Aliases, Funções Zsh e Variáveis de API

### 2.1. Atalhos de produtividade (`setup/zsh/aliases`)

```bash
cat << 'EOF' > ~/.exegol/my-resources/setup/zsh/aliases
# Navegação e utilitários
alias ws='cd /workspace'
alias serve='python3 -m http.server 8000'
alias myip='ip -4 -br a | grep -E "eth|wlan|enp|tun"'

# Enumeração rápida
alias nmap-fast='nmap -sC -sV -T4 --min-rate 1000 -oN /workspace/nmap_fast.txt'
alias nmap-all='nmap -p- -T4 --min-rate 2000 -oN /workspace/nmap_allports.txt'
EOF
```

### 2.2. Funções dinâmicas e chave da API do VirusTotal (`setup/zsh/zshrc`)
Adicione funções auxiliares para organização de alvos/listeners e configure a variável `VT_API_KEY` com permissão restrita (`chmod 600`):

```bash
cat << 'EOF' > ~/.exegol/my-resources/setup/zsh/zshrc
# Cria diretório do alvo em /workspace e entra nele
target() {
  mkdir -p "/workspace/$1" && cd "/workspace/$1"
}

# Inicia listener Netcat com rlwrap (padrão: porta 4444)
rev() {
  rlwrap nc -lvnp "${1:-4444}"
}

# API Key gratuita do VirusTotal v3 (usada pelo script triagem-forense)
export VT_API_KEY="SUA_CHAVE_API_AQUI"
EOF
chmod 600 ~/.exegol/my-resources/setup/zsh/zshrc
```

> **Nota de Permissão:** Caso algum arquivo em `~/.exegol` tenha sido criado anteriormente como `root`, restaure a propriedade para o seu usuário com `sudo chown -R $USER:$USER ~/.exegol`.

---

## 3. Cheatsheets Personalizadas no Arsenal

O **Arsenal** (`arsenal` ou atalho `a`) indexa arquivos `.md` dentro de `setup/arsenal-cheats/`. A sintaxe utiliza:
* `# Categoria` e `## Nome do Comando` para título e busca;
* `% tag1, tag2` para palavras-chave de filtro;
* `<variavel>` ou `<variavel|valor_padrao>` para parâmetros interativos preenchíveis via `>set variavel=valor`.

### 3.1. OSINT & Reconhecimento Passivo (`osint/osint-recon.md`)

````bash
cat << 'EOF' > ~/.exegol/my-resources/setup/arsenal-cheats/osint/osint-recon.md
# OSINT & Reconhecimento Passivo

## Subfinder - Enumeração Passiva de Subdomínios
% osint, subfinder, subdomains, recon

```bash
subfinder -d <domain> -all -silent -o /workspace/subdomains_<domain>.txt
```

## crt.sh - Subdomínios via Certificate Transparency (Sem API Key)
% osint, crtsh, ssl, subdomains, passive

```bash
curl -s "https://crt.sh/?q=%25.<domain>&output=json" | jq -r '.[].name_value' | sed 's/\*\.//g' | sort -u | tee /workspace/crtsh_<domain>.txt
```

## theHarvester - Coleta de E-mails, Hosts e Subdomínios
% osint, theharvester, emails, hosts

```bash
theHarvester -d <domain> -b <sources|crtsh,dnsdumpster,hackertarget,rapiddns> -f /workspace/harvester_<domain>
```

## ExifTool - Extração de Metadados de Documentos e Imagens
% osint, forense, exiftool, metadata

```bash
exiftool -a -u -g1 <file> | tee /workspace/metadata_out.txt
```

## WHOIS & DIG - Infraestrutura DNS e Registro
% osint, whois, dig, dns, asn

```bash
whois <domain> && dig ANY <domain> +noall +answer
```
EOF
