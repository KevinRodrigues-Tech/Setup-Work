# Infraestrutura de Cibersegurança com Agentes IA — Instalação, MCPs e Skills

Documentação completa da implantação, configuração de rede, isolamento de execução, servidores **MCP (Model Context Protocol)** customizados, **Habilidades (`SKILL.md`)** e templates institucionais utilizados na operação de cibersegurança no ambiente **Arch Linux + OpenBot**.

---

## 1. Visão Geral da Infraestrutura e Estrutura de Diretórios

A arquitetura foi projetada sobre um host **Arch Linux** utilizando o **OpenBot** como motor de agentes, separando estritamente coleta passiva, execução ofensiva/forense isolada e documentação executiva.

### 1.1 Organização do Sistema de Arquivos

```text
/home/rodrigues/OpenBot/
├── Agents/
│   └── agent-<uuid>/               # Workspace nativo e isolado de cada agente
│       ├── analysis/               # Rascunhos, CSVs filtrados, bancos derivados e parsing
│       ├── evidence/               # Evidências brutas e artefatos originais (somente leitura)
│       ├── reports/                # Laudos técnicos, linhas do tempo e relatórios finais (MD/PDF)
│       ├── scripts/                # Scripts auxiliares e parsers em Python
│       └── templates/              # Modelos institucionais (ex.: modelo_laudo.md)
├── Shared/
│   └── Transfers/                  # Barramento local de passagem de bastão (handoff) entre agentes
└── mcps/
    ├── isolated-exec/              # Servidor MCP STDIO: SandboxExec (Kali SSH + Docker Exegol)
    └── threat-intel/               # Servidor MCP STDIO: ThreatIntel (VT + AbuseIPDB + Shodan)
```

### 1.2 Inicialização dos Diretórios Padronizados

Comando utilizado para criar as subpastas internas em todos os workspaces nativos dos agentes e o diretório compartilhado de transferência:

```bash
for dir in /home/rodrigues/OpenBot/Agents/agent-*; do
  mkdir -p "$dir"/{evidence,analysis,reports,scripts,templates}
done
mkdir -p /home/rodrigues/OpenBot/Shared/Transfers
```

---

## 2. Ambiente de Execução Isolada (VM Kali Linux + Docker/Exegol)

Nenhuma ferramenta ofensiva ou utilitário forense pesado roda diretamente no sistema operacional principal (Arch Linux). Toda execução ativa ocorre em dois alvos isolados:
1. **VM Kali Linux (`192.168.122.50`)** virtualizada via QEMU/KVM (`libvirt` na interface bridge `virbr0`).
2. **Contêineres Docker efêmeros** restritos ao prefixo `exegol-*`.

### 2.1 Configuração de Rede e SSH na VM Kali Linux

Dentro da VM Kali, o serviço SSH foi habilitado para escutar na rede interna `192.168.122.0/24` com chaves de host geradas:

```bash
sudo ssh-keygen -A
sudo systemctl enable --now ssh
ss -tlnp | grep :22
```

### 2.2 Resolução de Bloqueio de Firewall no Host (Arch Linux)

Como o Docker ativa o módulo `br_netfilter` no kernel e o `libvirt` cria regras próprias na tabela `libvirt_network` do `nftables` (além das políticas padrão `DROP` do UFW no `iptables`), o tráfego iniciado do host para a bridge `virbr0` sofria *timeout*.

Regras aplicadas no **Arch Linux (host)** para liberar a comunicação bidirecional com `192.168.122.50`:

```bash
# 1. Liberação na tabela libvirt_network e inet filter do nftables
sudo nft insert rule ip libvirt_network guest_input oifname "virbr0" ip daddr 192.168.122.0/24 accept
sudo nft insert rule inet filter output oifname "virbr0" accept
sudo nft insert rule inet filter input iifname "virbr0" accept

# 2. Liberação no topo das cadeias INPUT, OUTPUT e FORWARD do iptables
sudo iptables -I INPUT 1 -i virbr0 -j ACCEPT
sudo iptables -I OUTPUT 1 -o virbr0 -j ACCEPT
sudo iptables -I FORWARD 1 -i virbr0 -j ACCEPT
sudo iptables -I FORWARD 1 -o virbr0 -j ACCEPT
```

### 2.3 Autenticação SSH sem Senha (`BatchMode`)

Para que o servidor MCP execute comandos de forma não interativa na VM Kali, a chave pública Ed25519 do host foi autorizada na VM e validada em `BatchMode`:

```bash
# Copiar chave pública para a VM Kali
ssh-copy-id -i ~/.ssh/id_ed25519.pub kali@192.168.122.50

# Validar execução remota sem prompt de senha
ssh -o BatchMode=yes kali@192.168.122.50 "whoami && hostname"
```

---

## 3. Servidores MCP Customizados (`STDIO`)

Foram desenvolvidos dois servidores MCP locais em Python (`FastMCP`) operando via `STDIO` para reduzir consumo de memória e aplicar controles rígidos de segurança.

### 3.1 `SandboxExec` — Execução Isolada em Kali VM e Docker

* **Diretório:** `/home/rodrigues/OpenBot/mcps/isolated-exec/`
* **Objetivo:** Fornecer uma ponte controlada para comandos ofensivos e forenses, bloqueando execução no host e aplicando *allowlist* estrita nos contêineres Docker (`exegol-*`).
* **Configuração no OpenBot (`Apps → Conectar a um MCP personalizado → STDIO`):**
  * **Nome:** `SandboxExec`
  * **Comando para iniciar:** `/home/rodrigues/OpenBot/mcps/isolated-exec/.venv/bin/python`
  * **Argumentos:** `/home/rodrigues/OpenBot/mcps/isolated-exec/server.py`
  * **Diretório de trabalho:** *(em branco)*
  * **Variáveis de ambiente:**
    * `ALLOWED_DOCKER_CONTAINERS` = `exegol-*`
    * `KALI_SSH_TARGET` = `kali@192.168.122.50`
    * `KALI_SSH_KEY` = `/home/rodrigues/.ssh/id_ed25519`
* **Ferramentas expostas (`3`):**
  * `list_isolated_targets`: Lista a disponibilidade da VM Kali e os contêineres Docker ativos que correspondem à *allowlist*.
  * `exec_in_kali_ssh`: Executa comandos dentro da VM Kali (`192.168.122.50`) via SSH em modo não interativo.
  * `exec_in_docker`: Executa comandos dentro de contêineres Docker ativos apenas se o nome corresponder ao padrão `exegol-*` (rejeitando qualquer outro contêiner do host).

---

### 3.2 `ThreatIntel` — Enriquecimento Unificado de IoCs

* **Diretório:** `/home/rodrigues/OpenBot/mcps/threat-intel/`
* **Objetivo:** Unificar consultas de reputação e infraestrutura (**VirusTotal**, **AbuseIPDB** e **Shodan**) em um único processo leve, com *defanging* automático (`[.]`, `hxxp://`, `hxxps://`) e *fallback* gratuito automático para o **Shodan InternetDB** (`internetdb.shodan.io`) caso não haja chave paga do Shodan.

#### Instalação do Ambiente Virtual

```bash
mkdir -p /home/rodrigues/OpenBot/mcps/threat-intel
python -m venv /home/rodrigues/OpenBot/mcps/threat-intel/.venv
/home/rodrigues/OpenBot/mcps/threat-intel/.venv/bin/pip install "mcp<2" httpx
```

#### Código Completo (`/home/rodrigues/OpenBot/mcps/threat-intel/server.py`)

```python
import os
import httpx
from mcp.server.fastmcp import FastMCP

mcp = FastMCP("ThreatIntel")


def _defang(text: str) -> str:
    if not text:
        return ""
    return (
        text.replace("https://", "hxxps://")
        .replace("http://", "hxxp://")
        .replace(".", "[.]")
    )


def _vt_headers() -> dict[str, str] | None:
    key = os.getenv("VT_API_KEY", "").strip()
    if not key:
        return None
    return {"x-apikey": key, "Accept": "application/json"}


def _format_vt_stats(attrs: dict) -> str:
    stats = attrs.get("last_analysis_stats", {})
    mal = stats.get("malicious", 0)
    susp = stats.get("suspicious", 0)
    harm = stats.get("harmless", 0)
    undet = stats.get("undetected", 0)
    total = mal + susp + harm + undet
    rep = attrs.get("reputation", "N/A")
    return f"Deteccoes: {mal}/{total} maliciosos, {susp} suspeitos | Reputacao VT: {rep}"


@mcp.tool()
async def vt_lookup_ip(ip: str) -> str:
    """Consulta reputacao, ASN e deteccoes de um endereco IPv4/IPv6 no VirusTotal."""
    headers = _vt_headers()
    if not headers:
        return "Erro: variavel VT_API_KEY nao configurada neste MCP."

    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.get(
            f"[https://www.virustotal.com/api/v3/ip_addresses/](https://www.virustotal.com/api/v3/ip_addresses/){ip.strip()}",
            headers=headers,
        )

    if resp.status_code == 404:
        return f"IP {_defang(ip)} nao encontrado no VirusTotal."
    if resp.status_code == 429:
        return "Erro: limite de requisicoes da API gratuita do VirusTotal atingido (4 req/min)."
    if resp.is_error:
        return f"Erro VirusTotal ({resp.status_code}): {resp.text[:200]}"

    attrs = resp.json().get("data", {}).get("attributes", {})
    asn = attrs.get("asn", "N/A")
    owner = attrs.get("as_owner", "N/A")
    country = attrs.get("country", "N/A")
    network = attrs.get("network", "N/A")
    return (
        f"VirusTotal IP: {_defang(ip)}\n"
        f"- {_format_vt_stats(attrs)}\n"
        f"- ASN: {asn} ({owner}) | Pais: {country} | Bloco: {network}"
    )


@mcp.tool()
async def vt_lookup_domain(domain: str) -> str:
    """Consulta reputacao, registrador e deteccoes de um dominio no VirusTotal."""
    headers = _vt_headers()
    if not headers:
        return "Erro: variavel VT_API_KEY nao configurada neste MCP."

    clean_domain = domain.strip().lower()
    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.get(
            f"[https://www.virustotal.com/api/v3/domains/](https://www.virustotal.com/api/v3/domains/){clean_domain}",
            headers=headers,
        )

    if resp.status_code == 404:
        return f"Dominio {_defang(clean_domain)} nao encontrado no VirusTotal."
    if resp.status_code == 429:
        return "Erro: limite de requisicoes da API gratuita do VirusTotal atingido (4 req/min)."
    if resp.is_error:
        return f"Erro VirusTotal ({resp.status_code}): {resp.text[:200]}"

    attrs = resp.json().get("data", {}).get("attributes", {})
    registrar = attrs.get("registrar", "N/A")
    cats = ", ".join(list(attrs.get("categories", {}).values())[:4]) or "N/A"
    return (
        f"VirusTotal Dominio: {_defang(clean_domain)}\n"
        f"- {_format_vt_stats(attrs)}\n"
        f"- Registrador: {registrar}\n"
        f"- Categorias: {cats}"
    )


@mcp.tool()
async def vt_lookup_hash(file_hash: str) -> str:
    """Consulta um hash MD5, SHA-1 ou SHA-256 de arquivo no VirusTotal."""
    headers = _vt_headers()
    if not headers:
        return "Erro: variavel VT_API_KEY nao configurada neste MCP."

    clean_hash = file_hash.strip().lower()
    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.get(
            f"[https://www.virustotal.com/api/v3/files/](https://www.virustotal.com/api/v3/files/){clean_hash}",
            headers=headers,
        )

    if resp.status_code == 404:
        return f"Hash {clean_hash} nao encontrado na base do VirusTotal."
    if resp.status_code == 429:
        return "Erro: limite de requisicoes da API gratuita do VirusTotal atingido (4 req/min)."
    if resp.is_error:
        return f"Erro VirusTotal ({resp.status_code}): {resp.text[:200]}"

    attrs = resp.json().get("data", {}).get("attributes", {})
    name = attrs.get("meaningful_name", "N/A")
    ftype = attrs.get("type_description", "N/A")
    threat = attrs.get("popular_threat_classification", {}).get(
        "suggested_threat_label", "N/A"
    )
    return (
        f"VirusTotal Hash: {clean_hash}\n"
        f"- {_format_vt_stats(attrs)}\n"
        f"- Nome comum: {name} | Tipo: {ftype}\n"
        f"- Classificacao sugerida: {threat}"
    )


@mcp.tool()
async def abuseipdb_check_ip(ip: str, max_age_days: int = 90) -> str:
    """Verifica historico de denuncias e score de abuso de um IP no AbuseIPDB."""
    key = os.getenv("ABUSEIPDB_API_KEY", "").strip()
    if not key:
        return "Erro: variavel ABUSEIPDB_API_KEY nao configurada neste MCP."

    days = max(1, min(max_age_days, 365))
    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.get(
            "[https://api.abuseipdb.com/api/v2/check](https://api.abuseipdb.com/api/v2/check)",
            headers={"Key": key, "Accept": "application/json"},
            params={"ipAddress": ip.strip(), "maxAgeInDays": days},
        )

    if resp.status_code == 429:
        return "Erro: limite diario da API gratuita do AbuseIPDB atingido."
    if resp.is_error:
        return f"Erro AbuseIPDB ({resp.status_code}): {resp.text[:200]}"

    data = resp.json().get("data", {})
    score = data.get("abuseConfidenceScore", 0)
    reports = data.get("totalReports", 0)
    users = data.get("numDistinctUsers", 0)
    isp = data.get("isp", "N/A")
    usage = data.get("usageType", "N/A")
    domain = _defang(data.get("domain", "") or "N/A")
    country = data.get("countryCode", "N/A")
    is_tor = "Sim" if data.get("isTor") else "Nao"
    last_rep = data.get("lastReportedAt", "Nunca")

    return (
        f"AbuseIPDB: {_defang(ip)} (janela de {days} dias)\n"
        f"- Confianca de abuso: {score}% ({reports} denuncias por {users} fontes)\n"
        f"- ISP: {isp} | Uso: {usage} | Dominio: {domain}\n"
        f"- Pais: {country} | No de saida Tor: {is_tor} | Ultima denuncia: {last_rep}"
    )


@mcp.tool()
async def shodan_lookup_ip(ip: str) -> str:
    """Consulta portas abertas, servicos e CVEs de um IP via Shodan (com fallback gratuito InternetDB)."""
    clean_ip = ip.strip()
    api_key = os.getenv("SHODAN_API_KEY", "").strip()

    async with httpx.AsyncClient(timeout=20.0) as client:
        if api_key:
            resp = await client.get(
                f"[https://api.shodan.io/shodan/host/](https://api.shodan.io/shodan/host/){clean_ip}",
                params={"key": api_key},
            )
            if resp.status_code == 200:
                data = resp.json()
                org = data.get("org", "N/A")
                os_name = data.get("os") or "N/A"
                ports = ", ".join(str(p) for p in data.get("ports", [])) or "Nenhuma"
                hostnames = ", ".join(_defang(h) for h in data.get("hostnames", [])) or "Nenhum"
                vulns = ", ".join(data.get("vulns", [])[:15]) or "Nenhuma listada"
                services = []
                for item in data.get("data", [])[:8]:
                    p = item.get("port")
                    prod = item.get("product") or item.get("_shodan", {}).get("module", "desconhecido")
                    ver = item.get("version") or ""
                    services.append(f"{p}/tcp ({prod} {ver}".strip() + ")")
                svc_line = ", ".join(services) or "N/A"
                return (
                    f"Shodan Host: {_defang(clean_ip)}\n"
                    f"- Organizacao: {org} | SO: {os_name}\n"
                    f"- Hostnames: {hostnames}\n"
                    f"- Portas abertas: {ports}\n"
                    f"- Servicos detectados: {svc_line}\n"
                    f"- CVEs associadas: {vulns}"
                )
            if resp.status_code == 404:
                return f"IP {_defang(clean_ip)} nao possui portas indexadas no Shodan."

        # Fallback gratuito via Shodan InternetDB (nao exige chave ou creditos)
        idb = await client.get(f"[https://internetdb.shodan.io/](https://internetdb.shodan.io/){clean_ip}")
        if idb.status_code == 404:
            return f"IP {_defang(clean_ip)} sem registros no Shodan / InternetDB."
        if idb.is_error:
            return f"Erro Shodan InternetDB ({idb.status_code}): {idb.text[:200]}"

        data = idb.json()
        ports = ", ".join(str(p) for p in data.get("ports", [])) or "Nenhuma"
        hostnames = ", ".join(_defang(h) for h in data.get("hostnames", [])) or "Nenhum"
        cpes = ", ".join(data.get("cpes", [])[:10]) or "Nenhum"
        tags = ", ".join(data.get("tags", [])) or "Nenhuma"
        vulns = ", ".join(data.get("vulns", [])[:15]) or "Nenhuma listada"
        return (
            f"Shodan InternetDB (Modo Gratuito): {_defang(clean_ip)}\n"
            f"- Hostnames: {hostnames}\n"
            f"- Portas abertas: {ports}\n"
            f"- CPEs / Tecnologias: {cpes}\n"
            f"- Tags: {tags}\n"
            f"- CVEs associadas: {vulns}"
        )


if __name__ == "__main__":
    mcp.run()
```

#### Configuração no OpenBot (`STDIO`)

* **Nome:** `ThreatIntel`
* **Comando para iniciar:** `/home/rodrigues/OpenBot/mcps/threat-intel/.venv/bin/python`
* **Argumentos:** `/home/rodrigues/OpenBot/mcps/threat-intel/server.py`
* **Diretório de trabalho:** *(em branco)*
* **Variáveis de ambiente:**
  * `VT_API_KEY` = `<sua_chave_virustotal>`
  * `ABUSEIPDB_API_KEY` = `<sua_chave_abuseipdb>`
  * `SHODAN_API_KEY` = `<sua_chave_shodan_ou_vazio>`
* **Ferramentas expostas (`5`):** `vt_lookup_ip`, `vt_lookup_domain`, `vt_lookup_hash`, `abuseipdb_check_ip`, `shodan_lookup_ip`.

---

### 3.3 Inventário Completo de Apps (MCPs) e Políticas de OpSec

| MCP (`Seus apps`) | Função na Arquitetura | Política de Segurança (OpSec) |
| :--- | :--- | :--- |
| **`SandboxExec`** | Execução remota na VM Kali (`SSH`) e Docker (`exegol-*`) | Restrito aos agentes ofensivos/forenses; proibido no OSINT e GRC. |
| **`ThreatIntel`** | Consultas passivas a VirusTotal, AbuseIPDB e Shodan | Ativo apenas em OSINT/CTI e DFIR; aplica *defanging* automático. |
| **`SearXNG`** | Metabuscador local (Docker) para dorks e advisories | Privacidade total nas buscas; desativado em AppSec e DFIR. |
| **`Firecrawl`** | Extração limpa de conteúdo web em Markdown | Usado exclusivamente em OSINT/CTI para leitura de artigos e relatórios. |
| **`playwright`** | Automação de navegador e captura de evidências visuais | Configurado com perfil de navegador isolado (`OSINT-Isolado`). |
| **`Context7`** | Consulta atualizada de documentação técnica de bibliotecas | Ativo apenas em AppSec para análise de código e criação de exploits. |
| **`filesystem`** | Leitura e escrita controlada nos workspaces e `Shared/` | Ativo em todos os agentes com escopo restrito às pastas vinculadas. |
| **`GitHub`** | Versionamento de scripts, playbooks e repositórios | Ativo nos agentes para consulta e versionamento de código. |
| **`Google Drive`** | Exportação e entrega de documentos finais em nuvem | **Desativado** nos agentes técnicos (evita vazamento de evidências); ativo apenas no agente GRC/Documentação. |

---

## 4. Habilidades Customizadas (`SKILL.md`)

Além das habilidades pré-instaladas aproveitadas (`dfir-sql-analysis`, `pdf`, suíte `strix` de AppSec/Pentest e suíte `ponytail` de revisão/auditoria de código — mantendo `analytics` e `extract-design-system` desativadas), foram criadas **4 habilidades estruturais (`SKILL.md`)** para padronizar os playbooks operacionais:

### 4.1 `cti-enrichment-pipeline`

```markdown
---
name: cti-enrichment-pipeline
description: Executa investigações estruturadas de OSINT e Threat Intelligence (CTI) encadeando SearXNG, Firecrawl, Playwright e ThreatIntel (VirusTotal, AbuseIPDB, Shodan), com defanging obrigatório de IoCs, correlação MITRE ATT&CK e relatórios estruturados.
---

# Pipeline de Investigação OSINT & Threat Intelligence (CTI)

Ative esta habilidade sempre que o usuário solicitar investigação de IPs, domínios, URLs, hashes, CVEs, campanhas de malware, superfície de ataque passiva ou monitoramento de ameaças.

## Regras Obrigatórias (Guardrails)
1. **Defanging Estrito:** Nunca exiba URLs, domínios ou endereços IP suspeitos em formato clicável. Converta obrigatoriamente `http://` para `hxxp://`, `https://` para `hxxps://` e substitua pontos por `[.]` (ex.: `198[.]51[.]100[.]42`, `dominio-malicioso[.]com`).
2. **Passividade Total:** Este agente não executa varreduras ativas nem exploração. Toda coleta deve ser exclusivamente passiva via `SearXNG`, `ThreatIntel`, `Firecrawl` e `playwright`.
3. **Preservação de Cotas de API:** O plano gratuito do VirusTotal permite 4 requisições/minuto. Priorize consultar apenas indicadores únicos e relevantes, evitando rajadas desnecessárias.
4. **Rastreabilidade:** Toda afirmação técnica ou indicador deve citar a fonte exata (URL original ou motor de inteligência onde foi obtido).

## Fluxo de Execução por Tipo de Alvo

### Fluxo A: Enriquecimento de Indicadores (IP, Domínio ou Hash)
1. **Triagem Reputacional (`ThreatIntel`):**
   - Para **IP**: consulte simultaneamente `vt_lookup_ip`, `abuseipdb_check_ip` e `shodan_lookup_ip`.
   - Para **Domínio**: consulte `vt_lookup_domain` e busque menções públicas no `SearXNG` (`"<dominio>"` e `site:<dominio>`).
   - Para **Hash**: consulte `vt_lookup_hash` e busque o hash no `SearXNG` para localizar relatórios de sandbox ou análises públicas.
2. **Contexto Público (`SearXNG` + `Firecrawl`):**
   - Pesquise os indicadores críticos no `SearXNG` (`categories="it"`) para identificar campanhas, famílias de malware ou atores associados.
   - Use `Firecrawl` para extrair o conteúdo limpo dos artigos técnicos mais relevantes. Use `playwright` apenas se a página exigir renderização JavaScript ou captura de tela como evidência.

### Fluxo B: OSINT de Superfície de Ataque Passiva (Organização ou Domínio)
1. **Dorks Estruturados (`SearXNG`):**
   - Subdomínios e ativos expostos: `site:<dominio> -www`
   - Painéis e rotas sensíveis: `site:<dominio> (inurl:admin OR inurl:login OR inurl:api OR inurl:dashboard)`
   - Documentos públicos indexados (`categories="files"`): `site:<dominio> (filetype:pdf OR filetype:xlsx OR filetype:docx OR filetype:sql OR filetype:env)`
2. **Correlação de Infraestrutura (`ThreatIntel`):**
   - Para IPs públicos identificados em fontes abertas, consulte portas, serviços e CVEs expostas via `shodan_lookup_ip`.

### Fluxo C: Boletim de Ameaças e CVEs Recentes
1. Pesquise no `SearXNG` com `categories="it"` e `time_range="week"` (ou `"month"`).
2. Leia as 2 a 3 fontes primárias mais completas com `Firecrawl`.
3. Extraia vetor de ataque, produtos afetados, disponibilidade de PoC público, IoCs e mitigações oficiais.

## Formato Padrão de Entrega
Estruture toda resposta final de investigação nas seguintes seções:
1. **Resumo Executivo e Classificação de Risco** (Crítico, Alto, Médio, Baixo ou Informativo + justificativa objetiva).
2. **Tabela de Indicadores Enriquecidos (IoCs)** (Indicador com *defang*, Tipo, Detecções VT, Score AbuseIPDB, Portas/CVEs Shodan, ASN/País).
3. **Análise Técnica e Mapeamento MITRE ATT&CK** (Táticas e Técnicas identificadas, ex.: `T1566 - Phishing`, `T1190 - Exploit Public-Facing Application`).
4. **Recomendações Defensivas** (Regras de bloqueio, assinaturas de detecção ou patches prioritários).
5. **Fontes Consultadas** (Lista de URLs com *defang* se forem maliciosas, ou normais se forem advisories oficiais).
```

---

### 4.2 `vuln-triage-reporting`

```markdown
---
name: vuln-triage-reporting
description: Padroniza a triagem, validação técnica e documentação profissional de vulnerabilidades encontradas em pentests, auditorias de código ou análises de API, incluindo cálculo CVSS v3.1, classificação CWE/OWASP, PoC reproduzível e plano de remediação.
---

# Triagem de Vulnerabilidades e Relatório Técnico OffSec

Ative esta habilidade sempre que concluir testes com Strix, análises de código-fonte, testes OWASP Top 10 ou comandos ofensivos no `SandboxExec`, ou quando o usuário pedir para documentar, priorizar ou redigir um achado de segurança.

## Regras Obrigatórias (Guardrails)
1. **Isolamento Estrito de Execução:** Qualquer comando de reconhecimento, fuzzing, validação de exploit ou script de teste deve rodar exclusivamente dentro do `SandboxExec` (`exec_in_docker` no Exegol ou `exec_in_kali_ssh` na VM Kali). Nunca execute ferramentas ofensivas diretamente no host.
2. **Proibição de Falsos Positivos:** Nunca reporte uma vulnerabilidade como "Confirmada" sem evidência concreta (resposta HTTP completa, saída de comando, linha exata de código vulnerável ou payload validado). Caso contrário, classifique explicitamente como "Suspeita / Requer Validação Manual".
3. **Preservação de Evidências:** Salve saídas brutas de ferramentas (Nmap, Nuclei, SQLMap, Burp/curl) na pasta `evidence/` do workspace e os relatórios consolidados em `reports/`.
4. **Sanitização de Dados Sensíveis:** Mascarar credenciais reais, tokens de produção ou PII capturados durante a prova de conceito (ex.: `eyJhbGci...REDACTED`).

## Fluxo de Triagem
1. **Deduplicação e Agrupamento:** Agrupe ocorrências idênticas da mesma falha em múltiplos endpoints sob um único achado raiz, listando todos os endpoints afetados.
2. **Classificação Técnica:**
   - Atribua o identificador **CWE** mais específico (ex.: `CWE-89` SQL Injection, `CWE-639` IDOR, `CWE-79` XSS).
   - Mapeie para a categoria **OWASP Top 10 (2021)** ou **OWASP API Security Top 10 (2023)**.
   - Estime o vetor e a pontuação **CVSS v3.1** (`AV`, `AC`, `PR`, `UI`, `S`, `C`, `I`, `A`).
3. **Validação de Impacto Real:** Explique o que um atacante consegue fazer na prática (ex.: leitura transversal de registros de outros tenants, execução remota de código como `www-data`), evitando descrições genéricas.

## Template Obrigatório por Vulnerabilidade Reportada

Para cada achado, utilize exatamente esta estrutura:

### [ID-00X] Título Objetivo da Vulnerabilidade
- **Severidade:** Crítica / Alta / Média / Baixa / Informativa (CVSS v3.1: `X.X` — `CVSS:3.1/AV:.../AC:.../PR:.../UI:.../S:.../C:.../I:.../A:...`)
- **Classificação:** `CWE-XXX` | `OWASP A0X:2021`
- **Status:** Confirmada / Potencial
- **Ativo / Endpoint / Arquivo Afetado:** `MÉTODO /rota` ou `caminho/arquivo.ext:linha`

**1. Descrição Técnica**
Explicação clara da causa raiz na implementação ou configuração.

**2. Prova de Conceito (PoC)**
Passos exatos para reproduzir, incluindo requisição HTTP bruta, comando executado no `SandboxExec` ou trecho de código vulnerável:
```http
POST /api/v1/recurso HTTP/1.1
Host: alvo.local
...
```

**3. Impacto de Negócio e Segurança**
Consequência direta caso a falha seja explorada em ambiente de produção.

**4. Remediação Recomendada**
Correção específica para a stack do projeto (incluindo exemplo de código seguro ou configuração corrigida).
```

---

### 4.3 `dfir-incident-triage`

```markdown
---
name: dfir-incident-triage
description: Estabelece protocolos de resposta a incidentes e forense digital (DFIR), garantindo preservação de cadeia de custódia com hashes SHA-256, trabalho exclusivo em cópias somente leitura, normalização de timestamps para UTC, extração de IoCs e construção de linha do tempo.
---

# Protocolo de Resposta a Incidentes e Triagem Forense (DFIR)

Ative esta habilidade em qualquer investigação de incidente, análise de imagens de disco/memória, logs de sistema/rede, artefatos de navegador, binários suspeitos ou montagem de linha do tempo forense. Trabalhe em conjunto com `dfir-sql-analysis` sempre que houver arquivos `.db`, `.sqlite`, `.csv`, `.json` ou `.parquet`.

## Regras Obrigatórias (Cadeia de Custódia)
1. **Integridade Primeiro:** Antes de qualquer manipulação, parsing ou consulta em um artefato novo em `evidence/` ou `analysis/`, calcule e registre seu hash **SHA-256** e tamanho em bytes.
2. **Imutabilidade da Evidência Original:** Nunca edite, renomeie ou grave sobre arquivos originais. Toda extração, descompressão ou conversão deve ser gravada em `analysis/derived_<nome>/`.
3. **Execução Pesada Isolada:** Ferramentas forenses especializadas (Volatility, SleuthKit, binwalk, strings, exiftool, yara, tshark) devem ser executadas exclusivamente dentro da VM Kali ou contêiner forense via `SandboxExec`.
4. **Padronização Temporal (UTC):** Converta todos os timestamps extraídos (Unix epoch, WebKit/Chrome timestamp, Windows FILETIME, logs locais) para o formato ISO-8601 em **UTC** (`YYYY-MM-DDTHH:MM:SSZ`), indicando o fuso original se conhecido.
5. **Defanging de Artefatos:** Aplique *defanging* (`[.]`, `hxxp://`) em qualquer domínio, URL ou IP suspeito extraído das evidências antes de exibi-lo no relatório.

## Fluxo de Triagem Forense

### Etapa 1: Registro e Identificação do Artefato
- Liste os arquivos recebidos, calcule o `SHA-256` e identifique o tipo real de arquivo (magic bytes / `file`), sem confiar apenas na extensão.

### Etapa 2: Extração de Artefatos e Persistência
Conforme o tipo de evidência, priorize a busca por:
- **Execução:** Prefetch, Shimcache, Amcache, histórico de shell (`.bash_history`, `ConsoleHost_history.txt`), logs de processo (`Sysmon EventID 1`, `4688`, `auditd`).
- **Persistência:** Crontabs, serviços systemd, Run/RunOnce keys, Scheduled Tasks, chaves SSH autorizadas (`authorized_keys`), webshells em diretórios web.
- **Rede e Exfiltração:** Conexões ativas/históricas, cache DNS, histórico e downloads de navegadores, transferências via `curl`, `wget`, `scp` ou `rclone`.
- **Autenticação:** Logins bem-sucedidos e falhos (`auth.log`, `secure`, Windows `EventID 4624/4625/4720`), escalonamento de privilégio (`sudo`).

### Etapa 3: Correlação com Threat Intelligence
- Extraia todos os hashes de binários desconhecidos e IPs externos anômalos encontrados e valide-os usando o conector `ThreatIntel` (`vt_lookup_hash`, `vt_lookup_ip`, `abuseipdb_check_ip`).

## Formato Padrão de Entrega Forense
1. **Sumário do Incidente** (Vetor inicial provável, escopo de comprometimento e status atual).
2. **Tabela de Cadeia de Custódia** (`Arquivo`, `Tamanho`, `SHA-256`, `Data/Hora Coleta UTC`).
3. **Linha do Tempo Consolidada (UTC)** (Tabela cronológica: `Timestamp UTC` | `Fonte/Artefato` | `Evento/Ação` | `Usuário/Processo` | `Relevância`).
4. **Indicadores de Comprometimento Extraídos (IoCs)** (IPs, domínios, hashes e caminhos de persistência com *defang*).
5. **Ações de Contenção e Erradicação** (Passos imediatos para isolar hosts, revogar credenciais e remover persistência).
```

---

### 4.4 `grc-lgpd-reporting`

```markdown
---
name: grc-lgpd-reporting
description: Traduz achados técnicos de OSINT, AppSec e DFIR em relatórios executivos para clientes, planos de ação 5W2H, mapeamentos de conformidade (ISO/IEC 27001, CIS Controls v8, NIST CSF 2.0) e pareceres técnicos alinhados à LGPD (Lei nº 13.709/2018, incluindo Arts. 46 e 48 e apoio a RIPD).
---

# Governança, Riscos, Conformidade (GRC), LGPD e Documentação Executiva

Ative esta habilidade sempre que o usuário solicitar a conversão de laudos técnicos (OSINT, Pentest/AppSec ou DFIR) em documentos formais para clientes, diretoria, auditoria ou departamento jurídico, bem como avaliações de maturidade, planos de remediação e pareceres técnicos vinculados à LGPD.

## Regras Obrigatórias (Guardrails de Entrega)
1. **Separação de Público (Executivo vs. Técnico):** Nunca misture payloads de exploração, comandos de terminal ou logs brutos no corpo do Sumário Executivo. Traduza métricas técnicas (CVSS, CWE, MITRE ATT&CK) em impacto operacional, financeiro, reputacional e regulatório. Detalhes técnicos sanitizados devem ficar isolados em um "Apêndice Técnico" ao final do documento.
2. **Sanitização e Confidencialidade:** Antes de gerar o entregável final, remova caminhos internos da máquina do analista (`/home/rodrigues/...`), IPs privados internos do laboratório, tokens e qualquer dado pessoal real que tenha aparecido em provas de conceito, substituindo por `[DADO_SANITIZADO]`.
3. **Higiene de Indicadores:** Mantenha o *defanging* (`[.]`, `hxxp://`) em qualquer URL, domínio ou IP malicioso citado no documento.
4. **Rigor Normativo (LGPD — Lei nº 13.709/2018):** Ao citar a LGPD, fundamente os apontamentos técnicos nos dispositivos aplicáveis:
   - **Art. 6º, VII e VIII:** Princípios da segurança e da prevenção.
   - **Art. 38:** Subsídios técnicos para o Relatório de Impacto à Proteção de Dados Pessoais (RIPD).
   - **Art. 46:** Dever de adotar medidas de segurança, técnicas e administrativas aptas a proteger os dados pessoais contra acessos não autorizados e incidentes.
   - **Art. 48:** Comunicação de incidente de segurança à ANPD e aos titulares quando houver risco ou dano relevante.
5. **Aviso de Escopo:** Deixe explícito que os pareceres elaborados possuem caráter **técnico-normativo de segurança da informação**, devendo ser validados pelo Encarregado (DPO) ou assessoria jurídica da organização antes de protocolamento formal.

## Modos de Entrega

### Modo A: Relatório Executivo de Diagnóstico / Pentest (Para Clientes)
Estruture o documento nas seguintes seções:
1. **Capa / Metadados do Documento:** Título do Projeto, Cliente/Alvo Avaliado, Data de Emissão, Classificação de Confidencialidade e Escopo.
2. **Sumário Executivo:** Visão geral em linguagem de negócios, postura atual de segurança, principais riscos identificados e tabela resumo por severidade (Crítica, Alta, Média, Baixa).
3. **Mapeamento de Conformidade e Controles:** Tabela relacionando cada achado técnico aos controles correspondentes em **CIS Controls v8**, **ISO/IEC 27001:2022** e **NIST CSF 2.0**.
4. **Plano de Ação Priorizado (Matriz 5W2H):** Tabela contendo `Prioridade`, `Ação Corretiva (What)`, `Justificativa de Risco (Why)`, `Responsável Sugerido (Who)`, `Prazo Recomendado (When)` e `Esforço/Complexidade (How)`.
5. **Apêndice Técnico Sanitizado:** Resumo limpo das evidências técnicas para a equipe de engenharia do cliente executar a correção.

### Modo B: Parecer de Adequação e Risco LGPD (Art. 46 e RIPD)
1. **Contexto do Tratamento e Superfície Avaliada:** Sistemas, APIs ou bancos de dados analisados e categorias de dados pessoais potencialmente expostos.
2. **Análise de Lacunas Técnicas (Gap Analysis):** Correlação entre vulnerabilidades ou falhas de controle encontradas e o descumprimento de medidas técnicas exigidas pelo Art. 46 da LGPD.
3. **Avaliação de Risco aos Titulares:** Probabilidade de exploração vs. Severidade do impacto aos direitos dos titulares.
4. **Controles Compensatórios e Plano de Adequação:** Medidas técnicas imediatas (criptografia, controle de acesso, segregação, logs) e administrativas.

### Modo C: Dossiê de Incidente de Segurança e Subsídio para Notificação (Art. 48 LGPD)
A partir de uma linha do tempo produzida pelo agente de DFIR, estruture:
1. **Resumo Factual do Incidente:** Data/hora da detecção (UTC), vetor inicial provável, sistemas afetados e status de contenção.
2. **Escopo de Dados e Titulares Impactados:** Natureza dos dados envolvidos (cadastrais, financeiros, sensíveis) e volume estimado.
3. **Medidas Técnicas Já Adotadas:** Ações de contenção, erradicação e preservação de evidências realizadas.
4. **Minuta Técnica para Comunicação à ANPD e aos Titulares:** Texto objetivo, claro e sem jargões excessivos descrevendo o ocorrido, os riscos relacionados e as recomendações de proteção aos titulares.
```

---

## 5. Template Institucional de Laudos (`templates/modelo_laudo.md`)

Padronização de entregáveis para consultoria independente (**Kevin Rodrigues** na identificação comercial e **Kevin de Morais Rodrigues Dutra** na assinatura formal), implantado na pasta `templates/` dos agentes:

````markdown
# [TÍTULO DO RELATÓRIO — EX.: DIAGNÓSTICO DE SEGURANÇA E CONFORMIDADE LGPD]
**Subtítulo:** [Ex.: Avaliação de Superfície Externa, Vulnerabilidades e Adequação Técnica]

---

## Metadados do Documento

| Campo | Detalhe |
| :--- | :--- |
| **Cliente / Organização Avaliada** | `[Nome da Empresa / Cliente]` |
| **Consultor Responsável** | `Kevin Rodrigues — Consultoria em Cibersegurança & Segurança da Informação` |
| **Código do Projeto / Caso** | `[KR-2026-001]` |
| **Versão do Documento** | `1.0 (Final)` |
| **Data de Emissão** | `[DD/MM/AAAA]` |
| **Classificação** | `CONFIDENCIAL — USO RESTRITO AO CLIENTE` |

---

## Controle de Revisões

| Versão | Data | Responsável | Descrição da Alteração |
| :--- | :--- | :--- | :--- |
| `0.1` | `[DD/MM/AAAA]` | `Kevin Rodrigues` | Consolidação inicial dos achados técnicos e mapeamento GRC. |
| `1.0` | `[DD/MM/AAAA]` | `Kevin Rodrigues` | Revisão executiva, sanitização de evidências e emissão final. |

---

## Aviso de Confidencialidade e Escopo Normativo

Este documento contém informações técnicas e estratégicas confidenciais destinadas exclusivamente à diretoria, gestores de tecnologia e equipe jurídica/conformidade de **`[Nome da Empresa / Cliente]`**. Sua reprodução ou distribuição a terceiros sem autorização expressa é vedada.

As análises e recomendações aqui descritas refletem o estado técnico dos ativos avaliados no período especificado e possuem caráter **técnico-normativo de segurança da informação**. Os apontamentos relacionados à **Lei Geral de Proteção de Dados Pessoais (LGPD — Lei nº 13.709/2018)** fornecem subsídios de engenharia e governança, devendo ser validados pelo Encarregado pelo Tratamento de Dados Pessoais (DPO) ou assessoria jurídica da organização antes de qualquer protocolamento regulatório.

---

## 1. Sumário Executivo

### 1.1 Visão Geral e Postura de Segurança
`[Parágrafo objetivo em linguagem de negócios resumindo o objetivo da avaliação, o nível geral de exposição encontrado e as prioridades imediatas para redução de risco operacional, financeiro e regulatório.]`

### 1.2 Distribuição de Achados por Severidade

| Nível de Severidade | Quantidade | Prazo Alvo de Mitigação | Impacto Predominante no Negócio |
| :--- | :---: | :---: | :--- |
| **Crítica** | `0` | Imediato (até 48h) | Comprometimento direto de dados pessoais, indisponibilidade total ou acesso administrativo não autorizado. |
| **Alta** | `0` | Curto Prazo (até 15 dias) | Exposição relevante de serviços internos, falha grave de controle de acesso ou risco elevado sob o Art. 46 da LGPD. |
| **Média** | `0` | Médio Prazo (até 30 dias) | Fragilidades de configuração ou ausência de camadas de defesa em profundidade que facilitam ataques direcionados. |
| **Baixa / Informativa** | `0` | Ciclo Regular (60–90 dias) | Melhorias de hardening, cabeçalhos de segurança e boas práticas de governança. |

---

## 2. Escopo e Metodologia

* **Ativos Avaliados:** `[Domínios, APIs, aplicações web, faixas de IP ou conjuntos de logs analisados]`
* **Período da Execução:** `[DD/MM/AAAA a DD/MM/AAAA]`
* **Abordagem Técnica:** `[Reconhecimento Passivo OSINT / Testes Controlados AppSec / Triagem Forense DFIR]`
* **Frameworks e Normas de Referência:**
  * **LGPD (Lei nº 13.709/2018):** Arts. 6º (Princípios de Segurança e Prevenção), 38 (RIPD), 46 (Medidas Técnicas e Administrativas) e 48 (Comunicação de Incidentes).
  * **CIS Controls v8:** Controles prioritários de higiene cibernética e defesa.
  * **ISO/IEC 27001:2022:** Controles organizacionais e tecnológicos do Anexo A.
  * **NIST CSF 2.0:** Funções *Govern, Identify, Protect, Detect, Respond, Recover*.
  * **OWASP Top 10 / ASVS:** Classificação de segurança em aplicações e APIs.

---

## 3. Matriz de Riscos e Conformidade (LGPD & Frameworks)

| ID | Título do Achado | Severidade | Impacto no Negócio | Enquadramento LGPD | Controles de Referência |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ACH-01` | `[Ex.: Ausência de Criptografia em Trânsito (HTTPS)]` | `Alta` | Interceptação de credenciais e dados de usuários em redes públicas. | `Art. 46 e Art. 6º, VII` | `CIS 3.10` \| `ISO A.8.24` \| `NIST PR.DS-02` |
| `ACH-02` | `[Ex.: Exposição de Versão de Serviços na Borda]` | `Baixa` | Facilita o mapeamento de vulnerabilidades conhecidas por atacantes. | `Art. 6º, VIII (Prevenção)` | `CIS 4.1` \| `ISO A.8.9` \| `NIST PR.PS-01` |

---

## 4. Plano de Ação Priorizado (Matriz 5W2H)

| Prioridade | O Quê (Ação Corretiva) | Por Quê (Risco Mitigado) | Quem (Responsável) | Quando (Prazo) | Como (Diretriz de Execução) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `1` | `[Ação técnica objetiva]` | `[Redução de impacto/conformidade]` | `Engenharia / Infra` | `Até 15 dias` | `[Resumo da implementação recomendada]` |
| `2` | `[Ação técnica objetiva]` | `[Redução de impacto/conformidade]` | `DevSecOps / AppSec` | `Até 30 dias` | `[Resumo da implementação recomendada]` |

---

## 5. Apêndice Técnico Sanitizado

> **Nota de Segurança:** Todos os indicadores externos neste apêndice foram neutralizados (*defanged*) e dados sensíveis ou identificadores internos foram sanitizados.

### [ACH-01] `[Título Técnico do Achado]`
* **Classificação:** `CWE-XXX` | `CVSS v3.1: X.X` | `OWASP A0X`
* **Ativo Afetado:** `[endpoint ou serviço sanitizado]`
* **Descrição da Causa Raiz:** `[Explicação clara para a equipe de engenharia do cliente]`
* **Evidência / Prova de Conceito Sanitizada:**
  ```text
  [Trecho limpo da requisição/resposta ou saída de validação sem caminhos locais]
  ```
* **Recomendação Técnica de Correção:** `[Configuração ou padrão de código seguro recomendado]`

---

**Elaborado por:**
**Kevin de Morais Rodrigues Dutra**
Consultor Independente em Cibersegurança & Segurança da Informação (`Kevin Rodrigues`)
````

---

## 6. Validação Ponta a Ponta Realizada

Para certificar o funcionamento integrado de toda a stack antes de operações reais, foi executado um ciclo completo de validação:
1. **Isolamento (`SandboxExec`):** Confirmação da execução remota na VM Kali (`192.168.122.50`) via `exec_in_kali_ssh` e bloqueio ativo de contêineres Docker fora da *allowlist* `exegol-*` via `exec_in_docker`.
2. **Coleta Passiva (`OSINT & CTI`):** Mapeamento passivo de `scanme.nmap.org` (`45.33.32.156`) via `ThreatIntel` e `SearXNG`, geração do boletim técnico e exportação do pacote JSON em `/home/rodrigues/OpenBot/Shared/Transfers/handoff_teste.json`.
3. **Validação Controlada (`AppSec / OffSec`):** Leitura do *handoff*, execução de `nmap` e `curl` exclusivamente na VM Kali, salvamento da evidência bruta em `evidence/`, formatação técnica com CVSS/CWE/PoC em `reports/` e geração de amostra de logs (`web_access_sample.csv`) na pasta compartilhada.
4. **Triagem Forense (`DFIR`):** Cópia imutável da evidência, cálculo de hash **SHA-256**, consulta tabular via SQL em Python (`duckdb`/`sqlite3`) com normalização temporal para **UTC**, enriquecimento dos IPs no `ThreatIntel` e emissão da linha do tempo.
5. **Consolidação Executiva (`GRC & LGPD`):** Geração de rascunho analítico (`analysis/rascunho_*.md`), validação humana e transferência sanitizada para `templates/modelo_laudo.md` com exportação em Markdown e PDF (`reports/`).
