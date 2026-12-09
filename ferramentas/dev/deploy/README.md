# ☁️ Arquitetura Híbrida de Infraestrutura — Cloudflare Pages & Railway

> Arquitetura de produção de baixo custo (~US$ 5/mês) e alta performance (nota 100 no Lighthouse) separando interfaces estáticas na *Edge Network* (**Cloudflare Pages**) de serviços persistentes em containers (**Railway**), projetada para suportar **Astro**, **Node.js**, **Evolution API** e **PostgreSQL** em monorepo.

* **Categoria:** Arquiteturas / Cloud, Deploy & Infraestrutura Web
* **Stack:** Astro • Node.js • Evolution API (WhatsApp WebSockets) • PostgreSQL • Docker • GitHub Monorepo
* **Capacidade Estimada:** Suporta confortavelmente de **20 a 50 clientes pagantes** no estágio inicial
* **Arquivo de referência:** `arquiteturas/infraestrutura-hibrida-cloudflare-railway.md`

---

## 🏗️ 1. Visão Geral da Topologia Híbrida

Sistemas web modernos desacoplam **onde a interface mora** (distribuição estática global) de **onde o motor executa** (processos contínuos e banco de dados):

```mermaid
flowchart TB
    Repo["🐙 GitHub Monorepo\n(Branch main)"]

    subgraph Edge["⚡ Front-End — Cloudflare Pages (Custo: US$ 0)"]
        CF["Edge Network (300+ Data Centers)\n• Landing Pages (Astro)\n• Painel Correty\n• Banda / Egress Ilimitado"]
    end

    subgraph Core["🚂 Back-End & Dados — Railway (A partir de US$ 5/mês)"]
        API["Container Docker 24/7\nNode.js + Evolution API\n(Sessão WebSocket Persistente)"]
        DB[("🐘 PostgreSQL\nRede Interna Privada\n(Latência Zero)")]
        API <-->|"Conexão Interna Segura"| DB
    end

    Users["🌐 Clientes & Leads\n(ex.: Vitória / Brasil)"]
    WA["💬 Servidores WhatsApp"]

    Repo -->|"Root: apps/rodrigues-legaltech-lp"| CF
    Repo -->|"Root: apps/sdr-chatbot-api"| API
    Users -->|"Carregamento em ms"| CF
    CF <-->|"Chamadas REST / API"| API
    API <-->|"WebSockets Contínuos"| WA
```

---

## ⚡ 2. Front-End na Edge: Cloudflare Pages

Para hospedar interfaces estáticas e híbridas (**Landing Pages em Astro** e **Painel Correty**), o **Cloudflare Pages** supera a Vercel e a AWS em custo-benefício e previsibilidade financeira:

* **Velocidade Extrema (*Edge Network*):** Ao contrário de um servidor tradicional centralizado em uma única região, a Cloudflare replica os arquivos estáticos compilados do Astro em **mais de 300 data centers ao redor do mundo**. Quando um cliente em Vitória (ES) acessa a página, o conteúdo é entregue diretamente a partir de um nó no Brasil em milissegundos.
* **Custo Zero Real (Sem Surpresas de Banda):** O plano gratuito da Cloudflare oferece **largura de banda ilimitada** (sem cobrança por saída de dados / *egress*). Se uma campanha da **Rodrigues PropTech** viralizar e gerar picos de milhares de acessos simultâneos, a Cloudflare absorve todo o tráfego gratuitamente — evitando faturas surpresa comuns na Vercel ou AWS.
* **Integração Nativa com Monorepo:**
  1. Conecte o repositório do GitHub ao Cloudflare Pages.
  2. Configure o **Root Directory** específico de cada projeto (ex.: `apps/rodrigues-legaltech-lp`).
  3. O Cloudflare compila apenas aquela pasta e ignora o restante do monorepo.

---

## 🚂 3. Back-End Persistente & Banco de Dados: Railway

Plataformas baseadas em *Serverless Functions* (como a Vercel) colocam funções para *"dormir"* após períodos de inatividade. Esse comportamento **quebra a Evolution API**, pois a integração com WhatsApp exige uma conexão **WebSocket persistente e ininterrupta** para manter a sessão ativa.

O **[Railway.app](https://railway.app)** resolve esse gargalo com containers contínuos:

* **Deploy de Containers 24/7 (Docker):** Lê diretamente o diretório `apps/sdr-chatbot-api` dentro do monorepo, constrói a imagem Docker e mantém o back-end **Node.js** ativo 24 horas por dia, preservando a conexão do bot da Evolution API sem hibernação.
* **PostgreSQL Gerenciado a Um Clique:** Permite provisionar uma instância do **PostgreSQL** dentro do mesmo projeto no Railway sem contratar provedores externos. A comunicação entre a API Node.js e o banco ocorre pela **rede interna privada** do Railway, garantindo latência mínima e sem expor a porta do banco à internet pública.
* **Modelo de Custo Previsível:** Opera no formato *pay-as-you-go* (pagamento proporcional ao consumo real de CPU/RAM), iniciando em torno de **US$ 5/mês**.

---

## ⚖️ 4. Por que Evitar a AWS no Início?

| Critério | Cloudflare Pages + Railway *(Recomendado)* | Vercel *(Serverless)* | AWS *(EC2 / ECS / RDS)* |
| :--- | :--- | :--- | :--- |
| **Custo Inicial** | **~US$ 5/mês** previsíveis | Gratuito no início, escala cara por banda/invocação | Variável; risco de faturas altas por erro de configuração |
| **Banda / Tráfego (Front)** | **Ilimitada** (Cloudflare Edge) | Limitada no plano gratuito | Cobrada por GB transferido (*Data Transfer Out*) |
| **WebSockets 24/7 (Evolution API)** | **Suporte nativo** (container contínuo) | **Incompatível** (funções dormem / timeout) | Suportado, mas exige gestão manual de instâncias |
| **Complexidade DevOps** | **Baixa** (deploy via Git + 1 clique no Postgres) | Baixa para front-end | **Alta** (VPCs, Subnets, Security Groups, IAM, Gateways) |
| **Foco Operacional** | **100% no código e no produto** | Front-end / Jamstack | Infraestrutura e engenharia de rede |

---

## 🔄 5. Fluxo Operacional Diário (CI/CD)

A rotina de desenvolvimento, validação e publicação funciona de ponta a ponta em três passos:

```mermaid
sequenceDiagram
    actor Dev as 👨‍💻 Desenvolvedor (Local)
    participant GH as 🐙 GitHub (branch main)
    participant CF as ⚡ Cloudflare Pages
    participant RW as 🚂 Railway (Docker + Postgres)

    Dev->>Dev: 1. Codifica e testa Astro + Node + Postgres via Docker Compose
    Dev->>GH: 2. git push origin main
    par Deploy Paralelo Automático
        GH->>CF: Webhook de alteração no front-end
        CF->>CF: Compila build estático do Astro (~1 min)
        CF-->>Dev: Atualiza site na Edge sem interrupção
    and
        GH->>RW: Webhook de alteração no back-end
        RW->>RW: Reconstrói imagem Docker (apps/sdr-chatbot-api)
        RW-->>Dev: Rolling swap da API sem derrubar conexões
    end
```

1. **Desenvolvimento Local:** Você codifica na sua estação e valida o front-end (**Astro**), a API (**Node.js / Evolution API**) e o **PostgreSQL** de forma integrada via **Docker Compose** local.
2. **Versionamento (`git push`):** Ao concluir e testar a alteração, envia o código para a branch `main` do GitHub (`git push origin main`).
3. **Deploy Automático Zero-Downtime:**
   * **Cloudflare Pages:** Detecta o commit, executa o build do Astro e publica a nova versão globalmente em cerca de **1 minuto**.
   * **Railway:** Detecta a alteração na pasta da API, reconstrói o container Docker e substitui a versão anterior de forma transparente, mantendo o serviço no ar.

---

## 📋 6. Referência Rápida de Mapeamento no Monorepo

| Serviço | Plataforma | Diretório Raiz no Monorepo | Responsabilidade |
| :--- | :--- | :--- | :--- |
| **Landing Pages (Astro)** | Cloudflare Pages | `apps/rodrigues-legaltech-lp` *(e demais LPs)* | Captação de leads, SEO e performance máxima (Lighthouse 100) |
| **Painel Correty** | Cloudflare Pages | Diretório específico do painel | Interface web de gestão e operação |
| **SDR Chatbot & Evolution API** | Railway (Docker) | `apps/sdr-chatbot-api` | Orquestração de mensagens, webhooks e sessão persistente WhatsApp |
| **Banco de Dados Principal** | Railway (PostgreSQL) | Instância gerenciada interna | Persistência relacional conectada via rede privada ao back-end |
