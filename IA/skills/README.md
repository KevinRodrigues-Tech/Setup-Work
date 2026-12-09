# 🏛️ Arquitetura Completa: Uso das 190 Skills Fora do Desenvolvimento

> Guia de referência operacional do ecossistema de **20 Plugins → 190 Skills** aplicadas a pesquisa, inteligência competitiva, design, multimídia, marketing, segurança, cloud e automações recorrentes.

* **Categoria:** Vibe Coding / Ecossistema de Skills & MCPs / Second-Brain-Kit
* **Filosofia:** **Second Brain (Obsidian)** = cérebro persistente | **Skills** = braços executores
* **Arquivo de referência:** `vibe-coding/arquitetura-190-skills-fora-dev.md` (ou `arquitetura-190-skills-fora-dev.md` no vault)
* **Última atualização:** `2026-11-22`

---

## ⚙️ Instalação de Skills e MCPs

### 1. Instalação via Terminal (CLI — Linux / Windows)
Execute no terminal com Node.js (`npx`) e Claude Code CLI instalados:

```bash
# Plugins Oficiais e Ecossistema
claude plugin install mattpocock-skills@claude-plugins-official
claude plugin marketplace add firebase/skills
claude plugin marketplace add heygen-com/hyperframes
claude plugin install hyperframes@hyperframes

# Skills via npx (Agent Skills, UI/UX, Design Systems, Shadcn, PDF)
npx skills add vercel-labs/agent-skills
npx skills add usestrix/strix
npx skills add [https://github.com/arvindrk/extract-design-system](https://github.com/arvindrk/extract-design-system) --skill extract-design-system
npx skills add inference-sh/skills
npx skills add [https://github.com/nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) --skill ui-ux-pro-max
npx skills add [https://github.com/mattpocock/skills](https://github.com/mattpocock/skills) --skill design-an-interface
npx skills add [https://github.com/shadcn-ui/ui](https://github.com/shadcn-ui/ui) --skill shadcn
npx skills add [https://github.com/anthropics/skills](https://github.com/anthropics/skills) --skill pdf
npx skills add [https://uizze.sh/](https://uizze.sh/)

# Dependência de navegador para testes/automação
npx playwright install chromium
```

### 2. Instalação via Slash Commands (Dentro do Claude Code)
Execute dentro de uma sessão interativa do Claude Code:

```text
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail

/plugin marketplace add cloudflare/skills
/plugin install cloudflare@cloudflare

/plugin marketplace add coreyhaines31/marketingskills
/plugin install marketing-skills

/plugin marketplace add higgsfield-ai/skills
/plugin install higgsfield@higgsfield
```

### 3. Servidores MCP Base
Garanta que os 4 servidores MCP abaixo estejam ativos na configuração global (`~/.claude.json`):
* **GitHub** (repositórios, PRs, issues e code search)
* **Context7** (documentação oficial atualizada de bibliotecas e frameworks)
* **Playwright** (automação e navegação web — integrado ao `Chromium-Agent`)
* **Chrome DevTools** (perfilamento de performance, LCP, memória, cookies e acessibilidade)

---

## 📊 Mapa Mestre das Capacidades (20 Plugins → 190 Skills)

| Domínio | Skills e Capacidades Principais |
| :--- | :--- |
| **🔍 Pesquisa & Inteligência** | `context7:query-docs` (docs atualizadas), `marketing-skills:competitor-profiling`, `marketing-skills:reverse-engineer-marketing`, `marketing-skills:customer-research`, `chrome-devtools-mcp:chrome-devtools`, `anthropics:pdf` (extração de PDFs), `higgsfield:websites` (análise de sites) |
| **🛡️ Segurança & Auditoria** | `claude-security:scan` (pipeline completo), `code-review` (bugs + security), `ponytail:ponytail-audit` (repo inteiro), `ponytail:ponytail-review` (PR/diff), `security-review` (branch atual), `chrome-devtools-mcp:cookie-debugging`, `chrome-devtools-mcp:a11y-debugging` |
| **🎨 Criação Visual & Multimídia** | `higgsfield:generate` (img/vid/3D/audio), `higgsfield:brandkit`, `higgsfield:product-photoshoot`, `higgsfield:marketplace-cards`, `higgsfield:youtube-thumbnail`, `higgsfield:faceless-video`, `higgsfield:soul-id` (avatar consistente), `figma:figma-generate-design`, `figma:figma-generate-diagram`, `icons8:icons8` + `ouch` + `illustration`, `icons8:design-tokens`, `icons8:motion` + `ui-polish` + `ux-check`, `prompt-forge` (img + video + voz) |
| **📈 Marketing & Crescimento** | `marketing-skills:launch` (60+ skills), `seo-audit`, `copywriting`, `cro`, `pricing`, `ads`, `emails`, `content-strategy`, `social`, `ab-testing`, `analytics`, `lead-magnets`, `referrals` |
| **☁️ Cloud & Infraestrutura** | `cloudflare:workers-best-practices`, `cloudflare:durable-objects`, `cloudflare:frameworks-on-cloudflare`, `cloudflare:web-perf` (Core Web Vitals), `cloudflare:wrangler` + `cf-cli`, `cloudflare:turnstile-spin`, `firebase` skills |
| **🧠 Conhecimento & Documentação** | `second-brain-architect` (vault completo), `second-brain-autopilot` (32 arquivos), `project-discovery-architect`, `prompt-forge` (geral/arch/spec/debug), `dataviz` (charts/dashboards), `figma:figma-spec` (PRDs em Figma), `anthropics:pdf` |
| **🤖 Automações & Agentes** | `superpowers:dispatching-parallel-agents`, `superpowers:subagent-driven-development`, `claude-security:scan` (workflow multi-agent), `loop` (tarefas recorrentes), `cron` (agendamento), `fewer-permission-prompts` |
| **⚙️ Qualidade & Processos** | `superpowers:writing-plans`, `superpowers:test-driven-development`, `superpowers:systematic-debugging`, `superpowers:verification-before-completion`, `superpowers:brainstorming`, `superpowers:finishing-a-development-branch`, `simplify` (refatoração), `claude-md-management:revise-claude-md` |

---

## 🎯 Casos de Uso Fora do Desenvolvimento — Arquitetura por Cenário

### 1️⃣ Inteligência Competitiva & Pesquisa de Mercado

```mermaid
graph TD
    A["Objetivo: Analisar Concorrente X"] --> B{"Que tipo de análise?"}

    B -->|"Perfil Completo"| C["marketing-skills:competitor-profiling"]
    B -->|"Como cresceu"| D["marketing-skills:reverse-engineer-marketing"]
    B -->|"Páginas de comparação"| E["marketing-skills:competitors"]
    B -->|"SEO / Tráfego"| F["marketing-skills:seo-audit"]
    B -->|"Anúncios ativos"| G["marketing-skills:ads"]
    B -->|"Site técnico"| H["chrome-devtools-mcp:chrome-devtools"]
    B -->|"PDFs / Whitepapers"| I["anthropics:pdf"]
    B -->|"Design system"| J["extract-design-system + icons8:design-tokens"]

    C --> K["Relatório: Positioning, Pricing, Features, Reviews"]
    D --> K
    E --> K
    F --> K
    G --> K
    H --> K
    I --> K
    J --> K

    K --> L["Salvar em 99-laboratorio/competitors/"]
    L --> M["Atualizar ICP + Positioning no Second Brain"]
```

#### Workflow Prático
```bash
# 1. Perfil completo do concorrente
/skill marketing-skills:competitor-profiling "Analise a empresa X (site: x.com)"

# 2. Engenharia reversa do growth
/skill marketing-skills:reverse-engineer-marketing "Como a empresa X cresceu nos últimos 12 meses?"

# 3. Auditoria técnica do site
/skill chrome-devtools-mcp:chrome-devtools "Audite performance, a11y, SEO de x.com"

# 4. SEO profundo
/skill marketing-skills:seo-audit "Auditoria SEO completa de x.com"

# 5. Extrair design system (para referência)
/skill extract-design-system "Extraia tokens e componentes de x.com"
/skill icons8:design-tokens "Crie design tokens baseados na extração"
```

---

### 2️⃣ Criação de Ativos Visuais & Multimídia (Brand, Marketing, Produto)

```mermaid
graph TD
    A["Necessidade Visual"] --> B{"Tipo de Ativo?"}

    B -->|"Brand Kit Completo"| C["higgsfield:brandkit"]
    B -->|"Product Photos"| D["higgsfield:product-photoshoot"]
    B -->|"Imagens / Vídeo / 3D / Áudio"| E["higgsfield:generate"]
    B -->|"YouTube Thumbnails"| F["higgsfield:youtube-thumbnail"]
    B -->|"Faceless Videos"| G["higgsfield:faceless-video"]
    B -->|"Avatar Consistente"| H["higgsfield:soul-id"]
    B -->|"Marketplace Cards"| I["higgsfield:marketplace-cards"]
    B -->|"Ícones UI"| J["icons8:icons8"]
    B -->|"Ilustrações Hero / Empty"| K["icons8:ouch"]
    B -->|"Design System Figma"| L["figma:figma-generate-library"]
    B -->|"Diagramas / Arquitetura"| M["figma:figma-generate-diagram"]
    B -->|"Motion / Animações"| N["icons8:motion"]
    B -->|"Polish Visual"| O["icons8:ui-polish"]
    B -->|"UX Copy"| P["icons8:ux-writing"]

    C --> Q["Entrega: PNG / SVG / Lottie / MP4 / PPTX / PDF"]
    D --> Q
    E --> Q
    F --> Q
    G --> Q
    H --> Q
    I --> Q
    J --> Q
    K --> Q
    L --> Q
    M --> Q
    N --> Q
    O --> Q
    P --> Q
```

#### Workflow Prático por Tipo

| Necessidade | Comando / Skill | Output |
| :--- | :--- | :--- |
| **Brand Kit do Zero** | `/skill higgsfield:brandkit "Crie brand kit para [produto]: logo, paleta, tipografia, mockups, brandbook PPTX/PDF"` | Sistema visual completo |
| **Product Photos Profissionais** | `/skill higgsfield:product-photoshoot "Product shot estilo Apple para [produto], modo: hero_banner + social_carousel + ad_creative_pack"` | Pack de imagens prontas para ads |
| **Imagens Generativas** | `/skill higgsfield:generate "Imagem: [prompt detalhado], modelo: gpt_image_2.6, estilo: [clean/minimal/corporate]"` | `PNG` / `SVG` / `GIF` |
| **Vídeo Marketing** | `/skill higgsfield:generate "Video: [prompt], modelo: seedance_2.5, duração: 15s, formato: 9:16"` | `MP4` |
| **Thumbnail YouTube** | `/skill higgsfield:youtube-thumbnail "Thumbnail para video sobre [tópico], estilo MrBeast, topic: [verdadeiro gap]"` | `PNG` otimizado para CTR |
| **Vídeo Explicativo** | `/skill higgsfield:faceless-video "Explainer 60s sobre [tópico], narrado, estilo documentário ilustrado"` | `MP4` finalizado |
| **Avatar Digital (Soul)** | `/skill higgsfield:soul-id "Treine meu Soul com [fotos], depois use em higgsfield:generate com --soul-id"` | ID reutilizável |
| **Ícones Consistentes** | `/skill icons8:icons8 "Preciso ícones para [dashboard/admin/mobile], pack: [line/flat/ios/material], 20 ícones"` | `SVG` / `PNG` / `Lottie` |
| **Ilustrações Onboarding** | `/skill icons8:ouch "Ilustrações para empty states: [first-login, no-data, error, success], estilo: [3d/flat/hand-drawn]"` | `SVG` / `PNG` / `MP4` / `Lottie` |
| **Design System no Figma** | `/skill figma:figma-generate-library "Crie design system no Figma: tokens, componentes, variants, themes light/dark"` | Arquivo Figma *production-ready* |
| **Diagrama Arquitetura** | `/skill figma:figma-generate-diagram "Diagrama de arquitetura: [descrição], tipo: system-architecture, mermaid"` | FigJam editável |

---

### 3️⃣ Segurança & Auditoria (Aplicações, Infra, Código)

```mermaid
graph TD
    A["Objetivo Segurança"] --> B{"Escopo?"}

    B -->|"Repo Inteiro"| C["claude-security:scan"]
    B -->|"PR / Diff Atual"| D["code-review + security-review"]
    B -->|"Auditoria Rápida"| E["ponytail:ponytail-audit"]
    B -->|"Review de Mudança"| F["ponytail:ponytail-review"]
    B -->|"Dívida Técnica"| G["ponytail:ponytail-debt"]
    B -->|"Debug Auth / Cookies"| H["chrome-devtools-mcp:cookie-debugging"]
    B -->|"A11y Compliance"| I["chrome-devtools-mcp:a11y-debugging"]
    B -->|"Memory Leaks"| J["chrome-devtools-mcp:memory-leak-debugging"]
    B -->|"LCP / Performance"| K["chrome-devtools-mcp:debug-optimize-lcp"]
    B -->|"Cloudflare Config"| L["cloudflare:cloudflare-one + cloudflare:turnstile-spin"]

    C --> M["Relatório: Findings ranked + patches"]
    D --> M
    E --> M
    F --> M
    G --> M
    H --> M
    I --> M
    J --> M
    K --> M
    L --> M
```

#### Workflow Prático
```bash
# 1. SCAN COMPLETO (recomendado mensal / pre-launch)
/skill claude-security:scan
# Args: scanRoot, mode: "comprehensive", effort: "high"
# Output: findings verificados por painel 3-lens + patches prontos para aplicar

# 2. AUDITORIA RÁPIDA DE REPO (semanal)
/skill ponytail:ponytail-audit
# Output: Bugs, security holes, performance, bloat, what to delete - ranked

# 3. CODE REVIEW DE PR (cada PR)
/skill code-review --level medium --max-findings 20
# Ou mais profundo:
/skill ponytail:ponytail-review

# 4. SECURITY REVIEW DA BRANCH ATUAL
/skill security-review

# 5. DEBUG ESPECÍFICO EM RUNTIME
/skill chrome-devtools-mcp:cookie-debugging "Diagnostique 401/403, session expiry, SameSite issues em [url]"
/skill chrome-devtools-mcp:a11y-debugging "Audite WCAG 2.1 AA em [url]: semantic HTML, ARIA, focus, contrast"
/skill chrome-devtools-mcp:memory-leak-debugging "Capture heap snapshots, compare, identifique leaks em [url]"
/skill chrome-devtools-mcp:debug-optimize-lcp "Otimize LCP em [url]: identifique bottlenecks, hero image, fonts"

# 6. CLOUDFLARE SECURITY
/skill cloudflare:cloudflare-one "Configure Zero Trust/Access para [app]"
/skill cloudflare:turnstile-spin "Implemente Turnstile bot verification em [form/login]"
```

---

### 4️⃣ Marketing & Crescimento (Do Zero ao Scale)

```mermaid
graph TD
    A["Fase do Produto"] --> B{"Qual Etapa?"}

    B -->|"Pré-Launch / Discovery"| C["project-discovery-architect"]
    B -->|"Positioning / ICP"| D["marketing-skills:product-marketing"]
    B -->|"Launch Planning"| E["marketing-skills:launch"]
    B -->|"SEO Foundation"| F["marketing-skills:seo-audit + programmatic-seo"]
    B -->|"Copywriting"| G["marketing-skills:copywriting"]
    B -->|"Landing Page CRO"| H["marketing-skills:cro"]
    B -->|"Pricing Strategy"| I["marketing-skills:pricing"]
    B -->|"Paid Ads"| J["marketing-skills:ads + ad-creative"]
    B -->|"Email Sequences"| K["marketing-skills:emails"]
    B -->|"Content Strategy"| L["marketing-skills:content-strategy"]
    B -->|"Social Media"| M["marketing-skills:social"]
    B -->|"A/B Testing"| N["marketing-skills:ab-testing"]
    B -->|"Analytics Setup"| O["marketing-skills:analytics + conversion-tracking"]
    B -->|"Attribution"| P["marketing-skills:attribution"]
    B -->|"Referral / Viral"| Q["marketing-skills:referrals + launch"]
    B -->|"Churn Prevention"| R["marketing-skills:churn-prevention"]
    B -->|"App Store"| S["marketing-skills:aso"]

    C --> T["Assets Gerados"]
    D --> T
    E --> T
    F --> T
    G --> T
    H --> T
    I --> T
    J --> T
    K --> T
    L --> T
    M --> T
    N --> T
    O --> T
    P --> T
    Q --> T
    R --> T
    S --> T
```

#### Workflow Prático por Fase

| Fase | Sequência de Skills | Entregáveis |
| :--- | :--- | :--- |
| **0. Discovery** | `project-discovery-architect` $\rightarrow$ `marketing-skills:product-marketing` | `.agents/product-marketing.md`, ICP, Positioning |
| **1. Pré-Launch** | `marketing-skills:launch` $\rightarrow$ `marketing-skills:seo-audit` $\rightarrow$ `marketing-skills:copywriting` | Launch checklist, SEO baseline, Hero copy |
| **2. Launch Week** | `marketing-skills:ads` $\rightarrow$ `marketing-skills:social` $\rightarrow$ `marketing-skills:emails` $\rightarrow$ `higgsfield:generate` | Campanhas ativas, assets visuais, sequências de e-mail |
| **3. Pós-Launch** | `marketing-skills:analytics` $\rightarrow$ `marketing-skills:cro` $\rightarrow$ `marketing-skills:ab-testing` | Tracking, otimização de conversão, experimentos |
| **4. Scale** | `marketing-skills:programmatic-seo` $\rightarrow$ `marketing-skills:referrals` $\rightarrow$ `marketing-skills:pricing` | SEO em escala, viral loops, otimização de preços |
| **5. Retenção** | `marketing-skills:churn-prevention` $\rightarrow$ `marketing-skills:emails` (win-back) $\rightarrow$ `marketing-skills:onboarding` | Redução de churn, reativação, ativação |

---

### 5️⃣ Pesquisa Técnica & Documentação (Context7 + PDF + Second Brain)

```mermaid
graph TD
    A["Necessidade de Conhecimento"] --> B{"Fonte?"}

    B -->|"Library Docs Atualizadas"| C["context7:query-docs"]
    B -->|"PDFs / Whitepapers"| D["anthropics:pdf"]
    B -->|"Decisões Arquiteturais"| E["second-brain-architect + ADR"]
    B -->|"Specs / Requirements"| F["figma:figma-spec"]
    B -->|"Diagramas Técnicos"| G["figma:figma-generate-diagram"]
    B -->|"Data Visualization"| H["dataviz"]
    B -->|"Prompt Engineering"| I["prompt-forge:*"]

    C --> J["Knowledge Base Atualizada"]
    D --> J
    E --> J
    F --> J
    G --> J
    H --> J
    I --> J
```

#### Workflow Prático
```bash
# 1. DOCS OFICIAIS SEMPRE ATUALIZADAS (use SEMPRE antes de codar)
# "Como usar [library] v[version] para [use-case]?"
# O context7 busca docs oficiais em tempo real

# 2. EXTRAÇÃO DE PDFs TÉCNICOS
/skill anthropics:pdf "Extraia: arquitetura, APIs e decisões de [whitepaper.pdf]"

# 3. CRIAR ADR (Architecture Decision Record)
# No vault: 99-laboratorio/decisions/YYYY-MM-DD-decision.md
# Template: Context, Decision, Consequences, Alternatives

# 4. DIAGRAMAS TÉCNICOS NO FIGJAM
/skill figma:figma-generate-diagram "Diagrama: [arquitetura/sequência/ERD/fluxo], mermaid syntax"

# 5. VISUALIZAÇÃO DE DADOS
/skill dataviz "Dashboard: [métricas], tipo: [line/bar/heatmap/funnel], theme: dark/light"

# 6. PROMPTS OTIMIZADOS PARA QUALQUER TAREFA
/skill prompt-forge:geral "Crie prompt para [tarefa complexa], output: XML/Markdown"
/skill prompt-forge:code "Prompt cirúrgico para [refactor/debug/security/audit]"
/skill prompt-forge:arch "Prompt arquitetura: [monorepo vs mono, tech stack, scaling]"
/skill prompt-forge:spec "Prompt para /speckit.specify/plan/tasks"
```

---

### 6️⃣ Automações Recorrentes (Loop + Cron + Subagentes)

```mermaid
graph TD
    A["Automação Recorrente"] --> B{"Frequência?"}

    B -->|"Minutos / Horas"| C["loop: /loop 30m /skill marketing-skills:analytics"]
    B -->|"Diário / Semanal"| D["cron: 0 9 * * 1 /skill ponytail:ponytail-audit"]
    B -->|"Event-driven"| E["hooks: settings.json → on: file_change → skill"]
    B -->|"Paralelo Independente"| F["superpowers:dispatching-parallel-agents"]

    C --> G["Output: Logs, Alertas, Relatórios"]
    D --> G
    E --> G
    F --> G
```

#### Exemplos Práticos
```bash
# 1. MONITORAMENTO SEMANAL DE REPO
# "Toda segunda 9h: ponytail-audit + security-review"
/loop 1w "/skill ponytail:ponytail-audit && /skill security-review"

# 2. MONITORAMENTO SEO DIÁRIO
/loop 1d "/skill marketing-skills:seo-audit 'Check ranking changes for [keywords]'"

# 3. COMPETITOR WATCH SEMANAL
/loop 1w "/skill marketing-skills:competitor-profiling 'Update profile for [competitor]'"

# 4. PERFORMANCE CHECK DIÁRIO (produção)
/loop 1d "/skill cloudflare:web-perf 'Audit [domain] CWV'"

# 5. PARALELISMO PARA TAREFAS INDEPENDENTES
/skill superpowers:dispatching-parallel-agents
# Tasks: [SEO audit, Competitor check, Performance, Security scan] → 4 agents simultâneos
```

---

### 7️⃣ Criação de Sites / Apps / Jogos Completos (`higgsfield:websites`)

```mermaid
graph TD
    A["higgsfield:websites"] --> B{"Tipo?"}

    B -->|"Website"| C["React 19 + TanStack Start + Cloudflare Worker"]
    B -->|"App (Auth + SDK)"| D["Sign in Higgsfield + fnf SDK + Quanta"]
    B -->|"Game (Multiplayer)"| E["Realtime rooms + DO + Game Art pipeline"]

    C --> F["Deploy: Cloudflare Worker (D1 / R2 / KV / DO / Containers)"]
    D --> F
    E --> F
```

#### Workflow Prático
```bash
# 1. WEBSITE (Landing, Portfolio, Blog, Docs)
/skill higgsfield:websites "Crie website: [descrição], tipo: website, deploy: true"

# 2. WEB APP (SaaS, Dashboard, Tool)
/skill higgsfield:websites "Crie app: [descrição], tipo: app, auth: true, deploy: true"

# 3. GAME (Multiplayer, Real-time)
/skill higgsfield:websites "Crie jogo: [descrição], tipo: game, multiplayer: true, deploy: true"

# 4. GAME ASSETS (Sprites, Textures, 3D, Audio)
/skill higgsfield:generate "Spritesheet: [personagem], 8 direções, 4 frames cada"
/skill higgsfield:generate "Tileable texture: [estilo], seamless"
/skill higgsfield:generate "3D character: [descrição], animated, GLB"
/skill higgsfield:generate "Game music: [mood], loopable, 2min"
```

---

## 🗂️ Organização no Second Brain (Obsidian Vault)

```text
99-discovery-e-laboratorio/
├── brainstorms.md                    # ← project-discovery-architect output
├── 00-identidade/
│   ├── vision.md
│   ├── mission.md
│   ├── values.md
│   └── principles.md
├── 01-contexto/
│   ├── market.md
│   ├── competitors/                  # ← competitor-profiling reports
│   │   ├── competitor-A.md
│   │   └── competitor-B.md
│   ├── icp.md
│   └── jtbd.md
├── 02-produto/
│   ├── product-strategy.md
│   ├── roadmap.md
│   ├── features.md
│   └── pricing.md                    # ← marketing-skills:pricing output
├── 03-design-system/
│   ├── tokens.md                     # ← icons8:design-tokens + higgsfield:brandkit
│   ├── components.md
│   ├── patterns.md
│   ├── accessibility.md
│   └── brand-assets/                 # ← higgsfield:brandkit + generate outputs
│       ├── logos/
│       ├── palettes/
│       ├── typography/
│       ├── mockups/
│       └── brandbook.pdf
├── 04-arquitetura/
│   ├── tech-stack.md
│   ├── data-model.md
│   ├── api-contracts.md
│   ├── infra.md                      # ← cloudflare skills decisions
│   └── security.md                   # ← claude-security:scan findings
├── 05-guardrails/
│   ├── security.md
│   ├── performance.md                # ← cloudflare:web-perf + chrome-devtools
│   ├── testing.md
│   └── observability.md
└── 99-laboratorio/
    ├── experiments.md
    ├── decisions/                    # ← ADRs (um por decisão arquitetural)
    │   ├── 2026-11-22-use-durable-objects.md
    │   └── 2026-11-22-adopt-tanstack-start.md
    ├── learnings.md
    ├── marketing/                    # ← marketing-skills outputs
    │   ├── launch-plan.md
    │   ├── seo-audit-2026-11.md
    │   ├── copy-hero.md
    │   ├── email-sequences/
    │   └── ab-test-results/
    ├── assets/                       # ← higgsfield + icons8 outputs
    │   ├── images/
    │   ├── videos/
    │   ├── thumbnails/
    │   ├── illustrations/
    │   └── icons/
    └── research/                     # ← context7 + pdf + competitor
        ├── library-docs/
        ├── whitepapers/
        └── competitor-analysis/
```

---

## 🎮 Cheat Sheet — Qual Skill Usar Quando (Fora de Dev)

| Cenário | Skill Principal | Skills de Apoio |
| :--- | :--- | :--- |
| *"Quero analisar o site do concorrente X"* | `marketing-skills:competitor-profiling` | `reverse-engineer-marketing`, `seo-audit`, `chrome-devtools-mcp`, `extract-design-system` |
| *"Preciso criar brand identity completa"* | `higgsfield:brandkit` | `higgsfield:generate`, `icons8:design-tokens`, `figma:figma-generate-library` |
| *"Product photos profissionais para ads"* | `higgsfield:product-photoshoot` | `higgsfield:generate` (lifestyle), `icons8:ouch` (props) |
| *"Vídeo para YouTube / TikTok / Reels"* | `higgsfield:generate` (video) / `higgsfield:faceless-video` | `higgsfield:youtube-thumbnail`, `marketing-skills:social` |
| *"Avatar digital consistente (minha cara)"* | `higgsfield:soul-id` | `higgsfield:generate` com `--soul-id` |
| *"Auditoria de segurança completa do repo"* | `claude-security:scan` | `ponytail:ponytail-audit`, `code-review`, `security-review` |
| *"Debug por que login não funciona"* | `chrome-devtools-mcp:cookie-debugging` | `chrome-devtools-mcp:chrome-devtools` |
| *"Site lento — otimizar LCP / CWV"* | `chrome-devtools-mcp:debug-optimize-lcp` | `cloudflare:web-perf`, `cloudflare:workers-profiling` |
| *"Memory leak na aplicação"* | `chrome-devtools-mcp:memory-leak-debugging` | — |
| *"A11y compliance WCAG 2.1"* | `chrome-devtools-mcp:a11y-debugging` | `icons8:ux-check` |
| *"Launch plan completo"* | `marketing-skills:launch` | `product-marketing`, `copywriting`, `ads`, `emails`, `higgsfield:generate` |
| *"SEO audit + strategy"* | `marketing-skills:seo-audit` | `programmatic-seo`, `ai-seo`, `content-strategy`, `schema` |
| *"Copy para landing / pricing / email"* | `marketing-skills:copywriting` | `copy-editing`, `ux-writing`, `marketing-psychology` |
| *"Otimizar conversão da landing"* | `marketing-skills:cro` | `ab-testing`, `analytics`, heatmaps (via `chrome-devtools`) |
| *"Pricing strategy"* | `marketing-skills:pricing` | `offers`, `paywalls`, `marketing-psychology` |
| *"Docs oficiais de [lib] atualizadas"* | `context7:query-docs` | — |
| *"Extrair info de PDF técnico"* | `anthropics:pdf` | — |
| *"Diagrama arquitetura / sequência / ERD"* | `figma:figma-generate-diagram` | `dataviz` para charts |
| *"Dashboard métricas / KPIs"* | `dataviz` | `marketing-skills:analytics` |
| *"Automatizar check semanal"* | `loop` / `cron` | `superpowers:dispatching-parallel-agents` |
| *"Site / App / Game deploy Cloudflare"* | `higgsfield:websites` | `cloudflare:frameworks-on-cloudflare`, `wrangler` |
| *"Design system no Figma do código"* | `figma:figma-generate-library` | `figma:figma-code-connect`, `icons8:design-tokens` |
| *"Implementar design Figma em código"* | `figma:figma-design-to-code` | `figma:figma-use`, `shadcn` |
| *"Ícones consistentes para UI"* | `icons8:icons8` | `icons8:design-tokens`, `icons8:motion` |
| *"Ilustrações hero / onboarding / empty"* | `icons8:ouch` | `icons8:illustration-animator` (Lottie/MP4) |
| *"Prompt otimizado para qualquer IA"* | `prompt-forge:geral` | `prompt-forge:code` / `arch` / `spec` / `img` / `video` / `voz` |

---

## 🚀 Exemplo End-to-End: *"Lançar Novo Produto SaaS"*

```bash
# === FASE 1: Discovery & Positioning (Dia 1-2) ===
/skill project-discovery-architect
# → Gera 99-discovery-e-laboratorio/brainstorms.md

/skill marketing-skills:product-marketing
# → Gera .agents/product-marketing.md (ICP, positioning, messaging)

# === FASE 2: Second Brain Autopilot (Dia 2-3) ===
/skill second-brain-autopilot
# → Preenche 32 arquivos + .specify/memory/constitution.md

# === FASE 3: Brand & Assets (Dia 3-4, Paralelo) ===
/skill higgsfield:brandkit "Brand kit para [produto]: tech B2B, clean, trust"
/skill higgsfield:product-photoshoot "Hero banner + social carousel + ad pack para [produto]"
/skill higgsfield:generate "Demo video 30s, modelo: seedance_2.5, estilo: product walkthrough"
/skill higgsfield:youtube-thumbnail "Thumbnail para demo video, gap: 'como [pain point] resolvido em 2min'"
/skill icons8:design-tokens "Tokens baseados no brandkit: cores, spacing, radii, shadows"
/skill figma:figma-generate-library "Design system no Figma com tokens + componentes shadcn"

# === FASE 4: Spec & Planning (Dia 4-5) ===
/speckit.specify "MVP: Auth, Dashboard, Billing, API"
/speckit.plan
/speckit.tasks

# === FASE 5: Marketing Launch Prep (Dia 5-7, Paralelo) ===
/skill marketing-skills:launch "Launch plan: Product Hunt, beta list, waitlist, email sequences"
/skill marketing-skills:copywriting "Hero copy + pricing page + feature pages"
/skill marketing-skills:seo-audit "Baseline SEO para [domain]"
/skill marketing-skills:programmatic-seo "Template pages: [integrações] + [casos de uso] + [alternativas]"
/skill marketing-skills:ads "Google/Meta campaigns: keywords, audiences, creatives"
/skill marketing-skills:emails "Welcome + onboarding + nurture + win-back sequences"
/skill marketing-skills:analytics "GA4 + GTM + conversion tracking + event naming"

# === FASE 6: Desenvolvimento (Dia 7+, Sprints) ===
# Loop: skill-orchestrator → writing-plans → TDD → subagent-driven → review → verify → ship
# Ver rotina completa em vibe-coding/pipeline-desenvolvimento.md

# === FASE 7: Pós-Launch (Contínuo) ===
/loop 1d "/skill marketing-skills:analytics 'Daily metrics check'"
/loop 1w "/skill marketing-skills:seo-audit 'Weekly ranking check'"
/loop 1w "/skill marketing-skills:ab-testing 'Review running tests'"
/loop 1w "/skill ponytail:ponytail-audit 'Weekly code health'"
/loop 1m "/skill claude-security:scan 'Monthly security scan'"
```

---

## 📋 Checklist Mestre para Qualquer Iniciativa Não-Dev

* [ ] **1. Definir objetivo claro** (1 frase, mensurável, com prazo)
* [ ] **2. Identificar skills necessárias** (consultar a tabela *Cheat Sheet* acima)
* [ ] **3. Verificar pré-requisitos** (assets, acessos, credenciais e dados)
* [ ] **4. Executar skills em ordem** (respeitando dependências primeiro)
* [ ] **5. Salvar outputs no vault** (`99-laboratorio/` + camadas correspondentes)
* [ ] **6. Criar ADR** em `99-laboratorio/decisions/` se houver decisão estratégica
* [ ] **7. Configurar automação** se a tarefa for recorrente (`loop` / `cron` / `hooks`)
* [ ] **8. Definir métricas de sucesso + dashboard** (`dataviz` + `analytics`)
* [ ] **9. Agendar review periódico** (semanal, quinzenal ou mensal)
* [ ] **10. Documentar learnings** em `99-laboratorio/learnings.md`

---

## 🎯 Exemplos de Prompts de Kickoff (Objetivos Reais)

| Objetivo | Comando / Prompt Inicial |
| :--- | :--- |
| **Análise Competitiva + Design** | `"Analisar 3 concorrentes principais e extrair design system"` |
| **Identidade + Mídia de Produto** | `"Criar brand kit + product photos + video demo para meu SaaS"` |
| **Auditoria Técnica Completa** | `"Auditoria completa de segurança + performance do meu repo"` |
| **Go-To-Market Completo** | `"Planejar launch completo: SEO, copy, ads, email, assets"` |
| **Vigilância Contínua** | `"Configurar monitoramento semanal: SEO, competidores, security, performance"` |
| **UI & Design System** | `"Criar landing page no Figma + design system + exportar para código"` |
| **Deploy Fullstack Edge** | `"Buildar site/app/game deployado no Cloudflare Workers"` |
| **Síntese Técnica** | `"Extrair arquitetura de 5 PDFs técnicos + criar ADRs"` |
| **Otimização Web Vitals** | `"Otimizar LCP + CWV do meu site em produção"` |
| **Alertas de Concorrentes** | `"Configurar automação de competitor watch + alerting"` |

---

> **Resumo da Filosofia:** Esta arquitetura conecta 100% das **190 skills** de forma orquestrada. Cada skill possui seu momento exato de ativação — nada fica instalado e esquecido. O **Second Brain (Obsidian)** atua como o cérebro persistente e as **Skills** atuam como os braços executores.
