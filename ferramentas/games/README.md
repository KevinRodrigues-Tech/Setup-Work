# 🎮 Games, Simuladores de Infraestrutura & Plataformas de Prática

> Guia de aprendizado prático (`#DEV` • `00-Tecnologia Geral`) reunindo jogos de simulação de hardware, redes, cloud e cibersegurança, ferramentas profissionais de laboratório e plataformas de treino ofensivo/defensivo (*wargames* e CTFs).

* **Categoria:** Estudos / Gamificação Técnica, Laboratórios & Prática
* **Foco:** Hardware, Redes, Cloud, SysAdmin, Automação, Hacking Ético e CTFs
* **Arquivo de referência:** `estudos/games-simuladores-pratica-tech.md`

---

## 🗺️ Progressão do Aprendizado Prático

```mermaid
flowchart LR
    G1["1. Games de Base & Infra\nPC Building Simulator • Tech Corp.\nStartup Company • while True: learn()"] --> G2["2. Games de Código & Cyber\nBitburner • Hacknet • Uplink\nGrey Hack • NITE Team 4 • EXAPUNKS"]
    G2 --> G3["3. Plataformas de Prática\nOverTheWire • TryHackMe\nHack The Box • CTFtime"]
    G3 --> G4["4. Laboratórios Profissionais\nPacket Tracer • GNS3 • EVE-NG\nProxmox • ESXi • Docker • Kubernetes"]
```

---

## 01 — Simulação de Hardware, Redes e Empresas Tech

### 🖥️ PC Building Simulator
Simulador detalhado de montagem, diagnóstico e manutenção de computadores completos, trabalhando diretamente com hardware físico, BIOS, cabeamento e resolução de problemas (*troubleshooting*).
* **O que você aprende na prática:**
  * Componentes de rede e hardware
  * Diagnóstico de falhas (*troubleshooting*)
  * Infraestrutura física
  * Conceitos de hardware *enterprise*

### 🏢 Tech Corp.
Simulador de gestão e operação de uma empresa de tecnologia, muito próximo da dinâmica de ambientes corporativos (*enterprise*).
* **O que você gerencia:**
  * Data centers e servidores
  * Redes internas e infraestrutura cloud
  * Ciclo de desenvolvimento de software
  * Equipes de T.I.

### 🚀 Startup Company
Focado na construção e escalabilidade de uma startup de tecnologia no modelo *Big Tech* (estilo Google/Amazon).
* **Conceitos trabalhados:**
  * Provisionamento de servidores e infraestrutura cloud
  * Escalabilidade e balanceamento de carga (*load balancing*)
  * Crescimento de plataforma e arquitetura SaaS

---

## 02 — Jogos de Cloud, Programação & SysAdmin

### 🤖 while True: learn()
Combina programação visual, lógica e arquitetura de dados em desafios progressivos.
* **Áreas abordadas:**
  * Machine Learning e Inteligência Artificial
  * Lógica de programação
  * Infraestrutura e pipelines de dados
* **Indicação:** Excelente porta de entrada para conectar **IA + Cloud**.

### ⚡ Bitburner *(O mais próximo de Cloud & DevOps real)*
Um dos simuladores mais completos e subestimados para quem estuda infraestrutura e automação. Toda a mecânica do jogo é controlada por código **JavaScript** real escrito pelo jogador.
* **O que você faz na prática:**
  * Programa scripts de automação e orquestração
  * Gerencia e provisiona servidores
  * Compra e escala infraestrutura computacional
  * Automatiza operações e rotinas de invasão
* **Equivalência no mundo real:** DevOps, Cloud, automação Linux, *scripting* e administração de sistemas (*SysAdmin*).

---

## 03 — Jogos de Cibersegurança, Hacking & Inteligência

### 💻 Hacknet
Simulador focado em invasão de sistemas operando diretamente através de um terminal estilo Linux.
* **O que você aprende:**
  * Comandos essenciais de terminal Linux e administração de sistemas
  * Conceitos básicos de hacking e estrutura da internet
  * Redes, SSH e servidores
  * Engenharia social e automação simples
* **Indicação:** Excelente para desenvolver mentalidade hacker e fundamentos de **Cyber + Redes**.

### 🌐 Uplink
Um clássico histórico dos simuladores de segurança e redes que influenciou praticamente todos os jogos modernos do gênero.
* **O que você aprende:**
  * Arquitetura de rede, proxies e encadeamento de roteamento
  * Conceitos clássicos de invasão de servidores
  * Rastreamento (*tracing*) e limpeza/cobertura de logs

### 🕵️ NITE Team 4
Simulador tático de operações de inteligência cibernética e *cyber warfare* inspirado em metodologias reais.
* **O que você aprende:**
  * **OSINT** (*Open-Source Intelligence*)
  * Reconhecimento e coleta estruturada de informações
  * Planejamento e execução de operações ofensivas simuladas

### 🧬 Grey Hack
Um dos simuladores de hacking e redes mais realistas disponíveis atualmente.
* **Recursos e mecânicas:**
  * Internet simulada persistente e ambiente multiplayer
  * Exploração de vulnerabilidades reais em sistemas simulados
  * Programação ativa e criação de ferramentas/malware fictício
* **Nível:** Avançado.

### ⚙️ EXAPUNKS
Jogo de programação de baixo nível (*assembly-like*) ambientado em um universo cyberpunk.
* **O que você aprende:** Lógica de programação estrita, manipulação de registradores, paralelismo e automação.

---

## 04 — Nível Profissional: Laboratórios Reais (Enterprise & Cloud)

Para avançar além dos simuladores gamificados e praticar com as mesmas ferramentas utilizadas em ambientes corporativos reais:

* **Simulação e Emulação de Redes:**
  * **Cisco Packet Tracer**
  * **GNS3**
  * **EVE-NG**
* **Virtualização e Hypervisors Bare-Metal:**
  * **VMware ESXi**
  * **Proxmox VE**
* **Containers e Orquestração:**
  * **Docker**
  * **Kubernetes**

> **Onde são usados profissionalmente:** Cloud Computing, **SOC** (*Security Operations Center*), **NOC** (*Network Operations Center*), Data Centers, **DevOps**, Infraestrutura *Enterprise* e **Cybersecurity**.

---

## 05 — Plataformas de Prática, Wargames & CTFs

### 🟢 TryHackMe
Provavelmente a melhor plataforma para começar na área de cibersegurança.
* **Diferenciais:** Combina explicação teórica passo a passo com prática imediata, caminhos de aprendizagem (*learning paths*) e laboratórios guiados.
* **O que você aprende:** Linux, Redes, Web Hacking, SOC (Blue Team), Forense Digital, Cloud Security e análise básica de malware.

### 📦 Hack The Box (HTB)
Uma das plataformas mais utilizadas no mundo para prática avançada em segurança ofensiva.
* **Recursos:** Máquinas vulneráveis realistas, desafios de CTF, laboratórios corporativos e certificações práticas.
* **O que você aprende:** Pentest completo, Web Hacking, **Active Directory**, escalonamento de privilégios (*Privilege Escalation*), exploração (*Exploitation*) em ambientes Linux e Windows.
* **Foco de carreira:** Pentester, Red Team e Bug Bounty Hunter.

### 🐧 OverTheWire
Plataforma clássica de *wargames* focada em domínio de terminal Linux e raciocínio técnico progressivo.
* **O que você aprende:** Bash, administração Linux, criptografia, exploração e *scripting*.
* **Destaque:** O wargame **Bandit** é referência obrigatória para consolidar linha de comando Linux.

### 🚩 CTFtime
Hub global que centraliza o calendário, rankings e arquivos de competições **Capture The Flag (CTF)** ao redor do mundo.
* **Categorias:** Reverse Engineering, Web, Crypto, Pwn (Binary Exploitation), Forense Digital e OSINT.

---

## 📊 Matriz Rápida de Escolha

| Plataforma / Jogo | Melhor Para | Foco Principal |
| :--- | :--- | :--- |
| **TryHackMe** | Iniciantes | Trilhas guiadas (teoria + prática) em Redes, Linux, Web e SOC |
| **Hack The Box** | Pentest profissional | Máquinas reais, Active Directory, Red Team e Bug Bounty |
| **OverTheWire** | Linux e terminal | Wargames em linha de comando (Bash, permissões, crypto) |
| **CTFtime** | Competições | Desafios globais de Reverse, Web, Crypto, Pwn, Forense e OSINT |
| **Bitburner** | Cloud & DevOps gamificado | Automação em JavaScript, servidores, scripts e SysAdmin |
| **Hacknet** | Mentalidade hacker | Terminal Linux, SSH, redes e conceitos iniciais de invasão |
| **Grey Hack** | Simulação avançada | Rede persistente multiplayer, exploração e desenvolvimento de scripts |
| **NITE Team 4** | OSINT e inteligência | Reconhecimento, coleta de informações e operações cibernéticas |
| **EXAPUNKS** | Lógica e baixo nível | Programação *assembly-like* e automação |
