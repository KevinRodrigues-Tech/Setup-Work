# ⚙️ Fluxo de Trabalho Operacional — Kali Linux em VM (QEMU/KVM)

Documentação detalhada do ciclo de vida operacional, organização de diretórios, protocolos de segurança e exemplos práticos de uso do **Kali Linux** virtualizado para auditorias de segurança, laboratórios ofensivos, OSINT e análise isolada de artefatos.

---

## 📑 Índice

- [Visão Geral do Ciclo Operacional](#-visão-geral-do-ciclo-operacional)
- [As 4 Fases do Fluxo de Trabalho](#-as-4-fases-do-fluxo-de-trabalho)
  - [Fase 1: Preparação e Escolha de Instância](#fase-1-preparação-e-escolha-de-instância)
  - [Fase 2: Estruturação de Diretórios e Evidências](#fase-2-estruturação-de-diretórios-e-evidências)
  - [Fase 3: Execução Técnica e Coleta](#fase-3-execução-técnica-e-coleta)
  - [Fase 4: Sanitização, Exportação e Encerramento](#fase-4-sanitização-exportação-e-encerramento)
- [Exemplos Práticos de Utilização](#-exemplos-práticos-de-utilização)
  - [Exemplo 1: Pentest / Auditoria em Alvo de Laboratório Isolado](#exemplo-1-pentest--auditoria-em-alvo-de-laboratório-isolado)
  - [Exemplo 2: Análise de Exploit ou Script Não Auditado (Modo Quarentena)](#exemplo-2-análise-de-exploit-ou-script-não-auditado-modo-quarentena)
  - [Exemplo 3: Sessão de OSINT e Plataformas Remotas (HTB / TryHackMe)](#exemplo-3-sessão-de-osint-e-plataformas-remotas-htb--tryhackme)
- [Checklist Rápido de Operação](#-checklist-rápido-de-operação)

---

## 🔄 Visão Geral do Ciclo Operacional

Nenhuma atividade é executada de forma improvisada dentro de uma máquina virtual permanente. Todo trabalho segue um fluxo fechado de **4 etapas** que garante reprodutibilidade, organização de evidências e zero contaminação entre projetos ou para o sistema hospedeiro (Host):

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ 1. PREPARAÇÃO                                                               │
│    Selecionar perfil de VM (Base + Snapshot / Clone Projeto / Descartável)  │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ 2. AMBIENTAÇÃO                                                              │
│    Validar isolamento de rede (virbr0/VPN), firewall (ufw) e pastas         │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ 3. EXECUÇÃO & DOCUMENTAÇÃO                                                  │
│    Recon ──► Enumeração ──► Análise/Exploração ──► Registro de Evidências   │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ 4. SANITIZAÇÃO & ENCERRAMENTO                                               │
│    Exportar relatórios limpos ──► Desmontar /mnt/host ──► Reverter/Excluir  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 🛠️ As 4 Fases do Fluxo de Trabalho

### Fase 1: Preparação e Escolha de Instância

Antes de iniciar qualquer tarefa, define-se qual instância será utilizada no `virt-manager` com base no nível de risco e na duração da atividade:

| Cenário de Trabalho | Instância Utilizada | Configuração de Rede e Disco |
| :--- | :--- | :--- |
| **Estudos diários, CTFs e labs confiáveis** | **VM Principal (`Kali-Linux`)** | Inicia a partir do snapshot `base-limpa`. Rede NAT (`virbr0`) + VPN do laboratório dentro da VM. |
| **Auditoria de software/web ou projeto dedicado** | **Clone Vinculado/Completo (`kali-proj-<nome>`)** | Clonado da VM Base desligada. Mantém ferramentas, proxies e evidências isoladas exclusivamente para aquele escopo. |
| **Testes de exploits desconhecidos ou arquivos suspeitos** | **Clone Descartável (`kali-sandbox-<data>`)** | Clonado da VM Base, **sem pasta compartilhada montada** e sem acesso à internet (se for análise estática/dinâmica de amostra). |

---

### Fase 2: Estruturação de Diretórios e Evidências

Dentro do Kali Linux, todo trabalho é centralizado em um diretório padronizado (`~/workspace`), evitando arquivos soltos na `Home` ou na área de trabalho. Isso facilita a exportação organizada para anotações locais (ex.: Obsidian) ou repositórios privados ao final da sessão.

```bash
# Criar árvore padrão para um novo projeto ou máquina alvo
mkdir -p ~/workspace/nome-do-alvo/{01-recon,02-enumeracao,03-exploits,04-loot,05-evidencias}
cd ~/workspace/nome-do-alvo
```

**Função de cada subdiretório:**
- `01-recon/`: Resultados de varreduras de portas (`nmap`), descoberta de subdomínios, DNS e tecnologias.
- `02-enumeracao/`: Saídas de fuzzing de diretórios (`ffuf`/`gobuster`), parâmetros, endpoints de API e mapeamento de superfície.
- `03-exploits/`: Scripts adaptados, payloads gerados e provas de conceito (PoCs).
- `04-loot/`: Credenciais obtidas, hashes, tokens, arquivos de configuração extraídos e bancos de dados.
- `05-evidencias/`: Capturas de tela numeradas, logs de terminal e rascunhos em Markdown das vulnerabilidades encontradas.

---

### Fase 3: Execução Técnica e Coleta

Durante a operação dentro da VM, seguem-se boas práticas para manter o ambiente estável e rastreável:

1. **Registro automático de terminal:** Sempre que executar testes críticos, grave a saída do terminal para auditoria posterior:
   ```bash
   script -a 05-evidencias/sessao-terminal.log
   ```
2. **Isolamento de sessões web:**
   - Utilize um navegador dedicado exclusivamente para interceptação de tráfego com proxy (**Burp Suite** / **OWASP ZAP**) e outro perfil limpo para consultas técnicas.
   - Nunca utilize contas pessoais dentro da VM.
3. **Firewall ativo (`ufw`):**
   - Mantenha `deny incoming` por padrão.
   - Caso precise receber um *reverse shell* ou servir um payload via HTTP temporário, libere apenas a porta específica durante o teste e remova a regra logo em seguida:
```bash
sudo ufw allow 4444/tcp
# ... após concluir o teste:
sudo ufw delete allow 4444/tcp
```

---

### Fase 4: Sanitização, Exportação e Encerramento

Ao concluir a sessão de trabalho ou auditoria:

1. **Filtrar e exportar apenas artefatos seguros:**
   - Transfira somente arquivos de texto puro (`.md`, `.txt`, `.json`, `.xml` de scans) e imagens (`.png`) da pasta `05-evidencias/` para a pasta compartilhada `/mnt/host` (que reflete em `~/kali-share` no Host).
   - **Nunca** copie binários, scripts baixados de terceiros ou arquivos suspeitos para `/mnt/host`.
2. **Desligar a VM e limpar o estado:**
   - **Se usou a VM Base:** Desligue (`sudo poweroff`), abra **Gerenciar snapshots da VM** no `virt-manager` e restaure o snapshot **`base-limpa`**.
   - **Se usou Clone de Projeto / Descartável:** Desligue a VM, clique com o botão direito sobre ela no `virt-manager` → **Excluir** e marque **Excluir arquivos de armazenamento associados**.

---

## 🧪 Exemplos Práticos de Utilização

### Exemplo 1: Pentest / Auditoria em Alvo de Laboratório Isolado

**Cenário:** Avaliar uma aplicação web e serviços expostos em uma VM alvo vulnerável (`192.168.122.50`) rodando na mesma rede NAT isolada (`virbr0`).

#### Passo 1 — Iniciar o ambiente e validar o isolamento
No terminal do Kali Linux:

```bash
# 1. Confirmar que o Kali está na rede isolada e enxerga o alvo
ip -br a
ping -c 2 192.168.122.50

# 2. Confirmar que o firewall interno está ativo
sudo ufw status

# 3. Preparar workspace do laboratório
mkdir -p ~/workspace/lab-webapp/{01-recon,02-enumeracao,03-exploits,04-loot,05-evidencias}
cd ~/workspace/lab-webapp
```

#### Passo 2 — Reconhecimento de portas e serviços
```bash
# Varredura rápida de portas TCP abertas seguida de detecção de versão e scripts padrão
nmap -p- --min-rate 2000 -T4 192.168.122.50 -oN 01-recon/all-ports.txt
nmap -sC -sV -p 22,80,8080 192.168.122.50 -oA 01-recon/services-detailed
```

#### Passo 3 — Enumeração Web e descoberta de rotas
```bash
# Identificar stack tecnológica da aplicação
whatweb [http://192.168.122.50](http://192.168.122.50) | tee 02-enumeracao/whatweb.txt

# Fuzzing de diretórios e arquivos ocultos
ffuf -u [http://192.168.122.50/FUZZ](http://192.168.122.50/FUZZ) \
     -w /usr/share/wordlists/dirb/common.txt \
     -mc 200,204,301,302,307,401,403 \
     -o 02-enumeracao/ffuf-dirs.json
```

#### Passo 4 — Documentar achados e exportar relatório
```bash
# Criar nota estruturada com as vulnerabilidades validadas
cat << 'EOF' > 05-evidencias/relatorio-lab.md
# Relatório Técnico — Lab WebApp (192.168.122.50)

## 1. Exposição de Diretório Administrativo (`/admin`)
- **Severidade:** Média
- **Evidência:** Endpoint `/admin` acessível sem restrição de IP, permitindo força bruta.
- **Recomendação:** Restringir acesso por rede e implementar bloqueio após tentativas falhas.
EOF

# Copiar apenas o relatório e logs de scan para o Host
mkdir -p /mnt/host/relatorios-lab
cp 05-evidencias/relatorio-lab.md 01-recon/services-detailed.nmap /mnt/host/relatorios-lab/
```

#### Passo 5 — Encerrar e restaurar estado limpo
```bash
sudo poweroff
```
No `virt-manager`: restaurar o snapshot `base-limpa` tanto no Kali quanto na VM alvo.

---

### Exemplo 2: Análise de Exploit ou Script Não Auditado (Modo Quarentena)

**Cenário:** Você encontrou uma Prova de Conceito (PoC) recém-publicada no GitHub ou recebeu um script suspeito para analisar o comportamento antes de confiar no código.

#### Passo 1 — Criar Clone Descartável no Host
1. Com a VM Base desligada no `virt-manager`, clique com o botão direito → **Clonar**.
2. Nomeie como `kali-quarentena-poc` com **Clonar este disco** selecionado.
3. Inicie o clone.

#### Passo 2 — Cortar pontes com o Host dentro da VM
Logo após fazer login no clone, desmonte a pasta compartilhada para impedir qualquer escrita no disco do Host:

```bash
sudo umount /mnt/host
mount | grep virtiofs || echo "Pasta compartilhada isolada com sucesso"
```

*(Opcional: Para análise estática sem comunicação externa, desative a interface de rede com `sudo nmcli networking off`.)*

#### Passo 3 — Inspeção estática antes de qualquer execução
```bash
mkdir -p ~/quarentena && cd ~/quarentena

# Baixar o repositório sem executar nada
git clone [https://github.com/exemplo/poc-analise.git](https://github.com/exemplo/poc-analise.git)
cd poc-analise

# Auditar strings, conexões de rede hardcoded, comandos base64 ou chamadas de sistema
grep -rnE "curl|wget|nc |bash -i|/dev/tcp|base64|eval|exec|os\.system|subprocess" .
```

#### Passo 4 — Destruição completa após o teste
```bash
sudo poweroff
```
No `virt-manager`: clique com o botão direito em `kali-quarentena-poc` → **Excluir** → marque **Excluir arquivos de armazenamento associados**. Nenhuma alteração ou resíduo permanece no sistema.

---

### Exemplo 3: Sessão de OSINT e Plataformas Remotas (HTB / TryHackMe)

**Cenário:** Conectar a um laboratório remoto via VPN mantendo o tráfego da rede virtual isolado do Host.

#### Passo 1 — Estabelecer túnel VPN dentro do Kali
Conectar a VPN **dentro da VM** (e não no Host) garante que apenas o Kali receba a interface `tun0` do laboratório, mantendo o sistema principal fora da rede do CTF:

```bash
# Iniciar conexão OpenVPN em background ou aba dedicada
sudo openvpn --config ~/Downloads/lab-vpn.ovpn --daemon

# Verificar atribuição da interface tun0
ip -br a show tun0
```

#### Passo 2 — Coleta OSINT organizada
```bash
mkdir -p ~/workspace/osint-alvo/{dominios,metadados,relatorio}
cd ~/workspace/osint-alvo

# Enumeração passiva de subdomínios e registros DNS
subfinder -d exemplo.com -silent -o dominios/subdomains.txt
dig +nocmd exemplo.com any +multiline +noall +answer > dominios/dns-records.txt
```

#### Passo 3 — Encerramento
Após salvar as anotações em `/mnt/host`, desligue a VM e restaure o snapshot `base-limpa` para limpar cookies, histórico de navegação e chaves de VPN temporárias.

---

## ✅ Checklist Rápido de Operação

### Antes de Começar (Pré-Sessão)
- [ ] A instância escolhida condiz com o risco (**Base** vs **Clone Projeto** vs **Clone Descartável**)?
- [ ] O firewall interno está ativo (`sudo ufw status` → `active`)?
- [ ] Se for análise de arquivo/script suspeito, `/mnt/host` foi desmontado (`sudo umount /mnt/host`)?
- [ ] A estrutura `~/workspace/<projeto>/` foi criada para organizar as saídas?

### Ao Terminar (Pós-Sessão)
- [ ] Os relatórios Markdown, prints e logs foram salvos em `/mnt/host`?
- [ ] Nenhum binário ou script não auditado foi copiado para a pasta compartilhada?
- [ ] A VM foi desligada corretamente (`sudo poweroff`)?
- [ ] O snapshot `base-limpa` foi restaurado (ou o clone descartável foi excluído com seu disco)?
