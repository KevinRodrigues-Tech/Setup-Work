# 🚀 Pipeline de Desenvolvimento — Vibe Coding (Claude Code)

> Arquitetura operacional completa unindo **Second Brain (Obsidian)**, **OpenDesign**, **SpecKit** e **Skills Especializadas** para conduzir projetos desde a ideação bruta até o deploy e crescimento (Growth).

* **Categoria:** Vibe Coding / Workflow & Arquitetura de Projetos / Second-Brain-Kit
* **Ferramentas centrais:** Claude Code CLI, Obsidian, OpenDesign Canvas/MCP, SpecKit
* **Arquivo de referência:** `vibe-coding/pipeline-desenvolvimento.md` (ou `pipeline-desenvolvimento.md` na raiz do vault)
* **Última atualização:** `2026-11-22`

---

## 🎯 Visão Geral do Pipeline

```mermaid
flowchart LR
    subgraph F0["FASE 0: IDEAÇÃO & DISCOVERY"]
        A["project-discovery-architect\n(Brainstorm + Dossiê 99-discovery/\n→ brainstorms.md)"]
    end

    subgraph F1["FASE 1: ARQUITETURA & SPEC"]
        B["second-brain-autopilot (5 rodadas)\n(Preenche 32 arquivos: 00-05 + 03-design-system\n→ .specify/memory/constitution.md)"]
    end

    subgraph F1_5["FASE 1.5: DESIGN & PROTOTIPAÇÃO"]
        OD["OpenDesign Canvas / MCP\n(Wireframes, Estados de Tela\n→ Sincroniza tokens.md)"]
    end

    subgraph F2["FASE 2: SPEC-DRIVEN DEV"]
        C["/speckit.specify\n→ /speckit.plan\n→ /speckit.tasks (tasks.md)"]
    end

    subgraph Bridge["ORQUESTRAÇÃO"]
        SO["skill-orchestrator\n(execution_plan.md + DAG\n+ skill_prompts/*.xml)"]
    end

    subgraph F3["FASE 3: IMPLEMENTAÇÃO ITERATIVA"]
        D["writing-plans\n→ test-driven-development\n→ subagent-driven-development"]
    end

    subgraph F4["FASE 4: QUALITY & SHIP"]
        H["code-review / ponytail-audit\n→ verification-before-completion\n→ finishing-a-development-branch"]
    end

    subgraph F5["FASE 5: MARKETING & GROWTH"]
        K["marketing-skills\n(launch, seo, copy, cro, pricing, ads)\n+ higgsfield (assets, video, brand)"]
    end

    A --> B --> OD --> C --> SO --> D --> H --> K
```

---

## 📋 FASE 0: `project-discovery-architect`

### Quando usar
* Início de qualquer projeto novo
* Pivot estratégico
* Feature grande com alta incerteza de produto

### O que faz
* Conduz entrevista profunda cobrindo visão de **Produto**, **Inovação** e **Arquiteto Sênior**.
* Extrai: Problema real, ICP (*Ideal Customer Profile*), Diferencial competitivo, *Moat* e Métricas de sucesso.
* Gera `99-discovery-e-laboratorio/brainstorms.md` (combustível para todas as fases seguintes).

### Como invocar
```bash
# No Claude Code
/skill project-discovery-architect

# Ou em linguagem natural:
# "Use project-discovery-architect para estruturar minha ideia de [X]"
```

### Output esperado
* `brainstorms.md` denso e estruturado + clareza total do *"porquê"* do produto.

---

## 🤖 FASE 1: `second-brain-autopilot` (O Motor)

### Quando usar
* Assim que existir um `brainstorms.md` substancial validado na Fase 0.

### O que faz (5 rodadas autônomas — 32 arquivos)

| Camada | Arquivos Gerados | Foco Principal |
| :--- | :--- | :--- |
| **`00-identidade`** | `vision.md`, `mission.md`, `values.md`, `principles.md` | *"Quem somos"* |
| **`01-contexto`** | `market.md`, `competitors.md`, `icp.md`, `jtbd.md` | *"Onde jogamos"* |
| **`02-produto`** | `product-strategy.md`, `roadmap.md`, `features.md`, `pricing.md` | *"O que construímos"* |
| **`03-design-system`** | `tokens.md`, `components.md`, `patterns.md`, `accessibility.md` | *"Como parece"* |
| **`04-arquitetura`** | `tech-stack.md`, `data-model.md`, `api-contracts.md`, `infra.md` | *"Como funciona"* |
| **`05-guardrails`** | `security.md`, `performance.md`, `testing.md`, `observability.md` | *"Como garantimos"* |
| **`99-laboratorio`** | `experiments.md`, `decisions.md` (ADR), `learnings.md` | *"Evolução contínua"* |

### Como invocar
```bash
/skill second-brain-autopilot

# Ou: "Rode o autopilot do segundo cérebro"
```

### Output esperado
* Vault Obsidian completo e interligado.
* `.specify/memory/constitution.md` (ponte obrigatória de regras para o SpecKit).

---

## 🎨 FASE 1.5: OpenDesign (Prototipação & Design Tokens)

### Quando usar
* Logo após o `second-brain-autopilot` gerar a camada `03-design-system/`.
* Antes de rodar `/speckit.plan` em features com interface visual complexa.
* Na criação de landing pages na **Fase 5 (Marketing / CRO)**.

### Fluxo de Execução
1. **Input:** Abra `03-design-system/tokens.md`, `patterns.md` e `02-produto/features.md` como base.
2. **Prototipação no OpenDesign:** Monte os wireframes, estados de tela (*loading*, *empty*, *error*) e fluxos de navegação.
3. **Extração & Sync:** Exporte os tokens atualizados (cores, tipografia, espaçamentos) e estruturas de layout para o repositório (ou conecte via servidor MCP no Claude Code).
4. **Atualização do Vault:** Reflita qualquer ajuste visual em `03-design-system/tokens.md` e `components.md` antes de gerar o plano técnico.

### Output esperado
* Telas validadas em `design/exports/` (ou acessíveis diretamente via MCP).
* `03-design-system/tokens.md` sincronizado com o visual real.

### Três Regras para Manter OpenDesign + SpecKit sem Atrito
1. **`tokens.md` é a ponte obrigatória:** Sempre que ajustar cores, bordas, fontes ou espaçamentos no OpenDesign, atualize `03-design-system/tokens.md` antes de rodar `/speckit.plan`. Isso garante que as tasks geradas pelo SpecKit já nasçam com os tokens exatos.
2. **Resolva estados de borda no canvas antes do TDD:** Desenhe no OpenDesign não só a *"tela feliz"*, mas também os estados de *empty state*, *loading* e erro de validação. Assim, o agente de testes já escreve testes de UI cobrindo esses cenários desde o início.
3. **Use o OpenDesign para estrutura, não para lógica:** Deixe o OpenDesign definir grid, hierarquia, componentes visuais e responsividade, enquanto o Claude Code aplica acessibilidade (`accessibility.md`), gerenciamento de estado e integração com os contratos de API (`04-arquitetura/api-contracts.md`).

---

## 📐 FASE 2: SpecKit — Especificação Executável

### Comandos SpecKit (integrados via `constitution.md`)
```bash
# 1. Especificar feature (gera spec.md em specs/###-feature/)
/speckit.specify "Feature: [descrição baseada no brainstorms.md]"

# 2. Planejar implementação (gera plan.md)
/speckit.plan

# 3. Gerar tasks executáveis (gera tasks.md)
/speckit.tasks
```

> **Dica de ouro:** O `constitution.md` gerado pelo autopilot já contém seus princípios, stack e restrições — o SpecKit obedece a ele automaticamente. *(Opcional: após gerar `tasks.md`, rode `/skill skill-orchestrator` para criar o plano paralelo em `execution_plan.md` e `skill_prompts/*.xml`).*

---

## ⚙️ FASE 3: Implementação — Rotina Diária

### 3.1 Planejamento de Sprint / Task (antes de codar)
```bash
# Para cada task do tasks.md:
/skill superpowers:writing-plans
```
* **Input:** `tasks.md` + arquivos relevantes da camada `04-arquitetura/`.
* **Output:** `implementation-plan.md` detalhando passos sequenciais, arquivos a criar/modificar, dependências, testes necessários e riscos/mitigações.

### 3.2 Execução com Subagentes Paralelos (tasks independentes)
```bash
/skill superpowers:subagent-driven-development
# Ou use o agente 'claude' com Task tool para fan-out paralelo:
```

| Agente | Responsabilidade | Fontes de Verdade (Camadas) |
| :--- | :--- | :--- |
| **Agente 1** | Backend & API | `04-arquitetura/api-contracts.md`, `data-model.md` |
| **Agente 2** | Frontend & UI Components | `03-design-system/components.md`, `tokens.md` + OpenDesign (`exports/` ou MCP) |
| **Agente 3** | Testes Automatizados | `05-guardrails/testing.md` |
| **Agente 4** | Infraestrutura & Deploy | `04-arquitetura/infra.md` |

### 3.3 TDD Obrigatório (antes de QUALQUER implementação)
```bash
/skill superpowers:test-driven-development
```
**Ciclo estrito por teste unitário / integração:**
1. 🔴 **Red:** Escreva o teste que falha.
2. 🟢 **Green:** Implemente o código mínimo necessário para o teste passar.
3. ♻️ **Refactor:** Refatore mantendo a suíte verde.
4. ✅ **Commit:** Registre com mensagem semântica.

### 3.4 Code Review Automatizado (antes de merge)
```bash
# Review padrão
/skill code-review --level medium --max-findings 20

# Auditoria profunda de PR/feature
/skill ponytail:ponytail-review

# Auditoria full-repo (semanal)
/skill ponytail:ponytail-audit
```

### 3.5 Verificação Antes de "Pronto"
```bash
/skill superpowers:verification-before-completion
```
**Checklist obrigatório antes de encerrar:**
* [ ] Todos os testes passam (`unit` + `integration` + `e2e`)
* [ ] `lint` e `typecheck` limpos (zero erros/warnings críticos)
* [ ] `build` de produção concluído com sucesso
* [ ] Todas as tarefas do `tasks.md` marcadas como concluídas
* [ ] ADR atualizado em `99-laboratorio/decisions.md` (se houve decisão arquitetural)
* [ ] Documentação sincronizada (`README`, API docs, changelog)

---

## 🔄 Rotina Semanal Recomendada

| Dia da Semana | Foco Principal | Skills & Comandos Chave |
| :--- | :--- | :--- |
| **Segunda-feira** | Planning + SpecKit | `writing-plans`, `/speckit.plan`, `/speckit.tasks`, `skill-orchestrator` |
| **Terça e Quarta** | Implementação & TDD | `subagent-driven-development`, `test-driven-development` |
| **Quinta-feira** | Review & Qualidade | `code-review`, `ponytail-review`, `simplify` |
| **Sexta-feira** | Ship, Docs & Aprendizado | `finishing-a-development-branch`, `verification-before-completion`, ADR update |
| **Sob demanda** | Marketing & Assets | `marketing-skills`, `higgsfield`, `icons8` |

---

## 🎨 Catálogo Rápido: Quando Usar Cada Skill Especializada

### Design & Frontend
| Necessidade | Skill |
| :--- | :--- |
| Desenhar interface do zero | `design-an-interface`, `ui-ux-pro-max` |
| Implementar código a partir do Figma | `figma:figma-design-to-code` |
| Gerar layout no Figma a partir do código | `figma:figma-generate-design` |
| Design system e tokens | `icons8:design-tokens`, `extract-design-system` |
| Ícones e ilustrações | `icons8:icons8`, `icons8:ouch` |
| Refinamento e polimento visual | `icons8:ui-polish` |
| Revisão de usabilidade (UX) | `icons8:ux-check` |
| Microcopy e textos de interface | `icons8:ux-writing` |
| Motion e animações | `icons8:motion`, `figma:figma-implement-motion` |
| Componentes Shadcn/UI | `shadcn` |
| Prototipação visual e wireframes em canvas aberto | OpenDesign (via MCP ou export para `design/`) |
| Sincronizar tokens visuais com o código | OpenDesign $\rightarrow$ `03-design-system/tokens.md` |

### Backend & Cloud (Cloudflare)
| Necessidade | Skill |
| :--- | :--- |
| Boas práticas em Workers | `cloudflare:workers-best-practices` |
| Estado distribuído e Durable Objects | `cloudflare:durable-objects` |
| Bancos e Storage (D1 / KV / R2) | `cloudflare:frameworks-on-cloudflare` |
| Deploy e desenvolvimento local | `cloudflare:wrangler`, `cloudflare:cf-cli` |
| Proteção anti-bot e e-mail transacional | `cloudflare:turnstile-spin`, `cloudflare:cloudflare-email-service` |
| Otimização de performance | `cloudflare:web-perf` |

### Marketing & Growth
| Necessidade | Skill |
| :--- | :--- |
| Plano de lançamento | `marketing-skills:launch` |
| Auditoria técnica e on-page de SEO | `marketing-skills:seo-audit` |
| Copywriting persuasivo | `marketing-skills:copywriting` |
| Otimização de conversão (CRO) e Landing Pages | `marketing-skills:cro` |
| Estratégia de precificação | `marketing-skills:pricing` |
| Campanhas de mídia paga (Ads) | `marketing-skills:ads` |
| Sequências e automação de e-mail | `marketing-skills:emails` |
| Estratégia de conteúdo | `marketing-skills:content-strategy` |

### AI Generative Assets (Higgsfield)
| Necessidade | Skill |
| :--- | :--- |
| Imagens, vídeo, 3D e áudio | `higgsfield:generate` |
| Identidade visual / Brand kit completo | `higgsfield:brandkit` |
| Fotos de produto | `higgsfield:product-photoshoot` |
| Deploy de site, app ou jogo | `higgsfield:websites` |
| Thumbnails para YouTube | `higgsfield:youtube-thumbnail` |
| Vídeos *faceless* | `higgsfield:faceless-video` |
| Avatar consistente (Soul ID) | `higgsfield:soul-id` |

### Debugging & Performance (Chrome DevTools MCP)
| Necessidade | Skill |
| :--- | :--- |
| Otimização de LCP e Core Web Vitals | `chrome-devtools-mcp:debug-optimize-lcp` |
| Depuração de vazamento de memória | `chrome-devtools-mcp:memory-leak-debugging` |
| Auditoria e correção de acessibilidade (A11y) | `chrome-devtools-mcp:a11y-debugging` |
| Inspeção de cookies, sessões e autenticação | `chrome-devtools-mcp:cookie-debugging` |
| Perfilamento geral de performance | `chrome-devtools-mcp:chrome-devtools` |

### Dados & Documentação
| Necessidade | Skill |
| :--- | :--- |
| Gráficos e dashboards | `dataviz` |
| Extração e processamento de PDF | `anthropics:pdf` |
| Diagramas (Mermaid) | `figma:figma-generate-diagram` |

---

## 🏗️ Arquitetura de Pastas Recomendada (Obsidian + Code)

```text
meu-projeto/
├── design/                         # ← Arquivos fonte e exports do OpenDesign
│   ├── canvas/                     # Projetos e telas abertas do OpenDesign
│   └── exports/                    # Tokens, SVGs e layouts exportados para o Claude Code
├── .claude/
│   ├── settings.json               # Hooks, permissões e servidores MCP
│   ├── keybindings.json            # Atalhos customizados
│   └── agents/                     # Subagentes customizados do projeto
├── .specify/
│   ├── memory/
│   │   └── constitution.md         # ← Gerado pelo autopilot (fonte da verdade)
│   ├── specs/
│   │   └── ###-feature/
│   │       ├── spec.md
│   │       ├── plan.md
│   │       └── tasks.md
│   └── templates/
├── 99-discovery-e-laboratorio/     # ← Vault Obsidian (Second Brain)
│   ├── brainstorms.md              # ← Output do project-discovery-architect
│   ├── 00-identidade/
│   ├── 01-contexto/
│   ├── 02-produto/
│   ├── 03-design-system/           # ← Sincronizado com design/exports/
│   ├── 04-arquitetura/
│   ├── 05-guardrails/
│   └── 99-laboratorio/
├── specs/                          # Atalho / link para .specify/specs/
├── src/                            # Código-fonte da aplicação
├── tests/                          # Testes unitários, integração e E2E
├── docs/                           # Documentação técnica pública
├── adr/                            # Architecture Decision Records
├── scripts/                        # Automação e utilitários de build/deploy
└── CLAUDE.md                       # Instruções globais do projeto para o Claude Code
```

---

## 🎯 Checklist de "Definição de Pronto" (Definition of Done)

### Por Task
* [ ] Testes escritos primeiro (TDD) e passando
* [ ] Implementação mínima, sem over-engineering (`ponytail`)
* [ ] Lint, typecheck e build passam sem erros
* [ ] Code review concluído (automatizado + humano se área crítica)
* [ ] ADR criado se houve decisão arquitetural relevante
* [ ] Documentação atualizada

### Por Feature (SpecKit)
* [ ] `spec.md` aprovado
* [ ] `plan.md` validado contra `.specify/memory/constitution.md`
* [ ] Todas as tarefas do `tasks.md` concluídas
* [ ] Testes de integração validados
* [ ] Deploy em ambiente de staging testado

### Por Release
* [ ] Changelog gerado
* [ ] Version bump semântico aplicado
* [ ] Release notes publicadas
* [ ] Assets de marketing prontos (se aplicável ao lançamento)
* [ ] Plano de rollback documentado

---

## 💡 Princípios de Ouro para a Rotina

1. **SpecKit manda:** `constitution.md` é a constituição do projeto; as specs são lei.
2. **Second Brain é vivo:** Atualize o vault a cada decisão relevante (registre ADRs em `99-laboratorio/decisions.md`).
3. **Ponytail evita bloat:** Busque sempre *"a menor mudança limpa que resolve o problema por completo"*.
4. **TDD não é opcional:** Testes funcionam como documentação executável e rede de segurança contra regressões.
5. **Subagentes para paralelismo:** Tasks sem dependência direta rodam em paralelo via agentes especializados.
6. **Verificação antes de afirmação:** Nunca declare uma etapa concluída sem rodar `verification-before-completion`.
7. **Marketing desde o dia 1:** Use `marketing-skills:product-marketing` para gerar `.agents/product-marketing.md` ainda na etapa de discovery.

---

## 🚀 Exemplo Prático: *"Quero criar um SaaS de notas com IA"*

```bash
# 1. DISCOVERY (30-60 min)
/skill project-discovery-architect
# → Gera 99-discovery-e-laboratorio/brainstorms.md

# 2. AUTOPILOT (5-10 min autônomo)
/skill second-brain-autopilot
# → Preenche os 32 arquivos + .specify/memory/constitution.md

# 3. PRIMEIRA FEATURE: "Auth + Onboarding"
/speckit.specify "Feature: Sistema de autenticação com magic link + onboarding progressivo"
/speckit.plan
/speckit.tasks

# 4. ORQUESTRAR & PLANEJAR IMPLEMENTAÇÃO
/skill skill-orchestrator "Implementar auth magic link + onboarding"
/skill superpowers:writing-plans
# Input: tasks.md + 04-arquitetura/tech-stack.md + api-contracts.md

# 5. EXECUTAR (em paralelo)
# Agente 1: Backend auth (Workers + D1)
# Agente 2: Frontend onboarding (React/Astro + shadcn + tokens do 03-design-system)
# Agente 3: Testes (Vitest + Playwright)

# 6. REVIEW + SHIP
/skill code-review --level medium
/skill superpowers:verification-before-completion
/skill superpowers:finishing-a-development-branch

# 7. MARKETING (em paralelo ao desenvolvimento)
/skill marketing-skills:product-marketing  # Cria .agents/product-marketing.md
/skill marketing-skills:launch            # Planeja o lançamento
/skill higgsfield:generate                # Gera hero image e vídeo demo
/skill higgsfield:brandkit                # Cria brand system completo
```

---

## 📌 Resumo: Loop Contínuo de Desenvolvimento

```mermaid
flowchart TD
    A["1. SPECIFY → /speckit.specify (O QUÊ)"] --> B["2. PLAN → /speckit.plan (O COMO — Arquitetura)"]
    B --> C["3. TASKS → /speckit.tasks (O QUANDO — Executável)"]
    C --> D["4. PLAN-DET → writing-plans / skill-orchestrator"]
    D --> E["5. TDD → test-driven-development (Testes Primeiro)"]
    E --> F["6. IMPLEMENT → subagent-driven-development (Paralelo)"]
    F --> G["7. REVIEW → code-review / ponytail-review (Qualidade)"]
    G --> H["8. VERIFY → verification-before-completion (Evidência)"]
    H --> I["9. SHIP → finishing-a-development-branch (Merge / Deploy)"]
    I --> J["10. LEARN → Atualiza Vault (ADR, decisions, learnings)"]
    J --> A
```

---

## 🔗 Links Rápidos & Notas de Uso no Obsidian

### Notas Atômicas Relacionadas
* `project-discovery-architect` | `second-brain-autopilot` | `second-brain-architect` | `second-brain-copilot`
* `speckit.specify` | `speckit.plan` | `speckit.tasks` | `skill-orchestrator`
* `writing-plans` | `subagent-driven-development` | `test-driven-development`
* `code-review` | `ponytail-review` | `verification-before-completion` | `finishing-a-development-branch`
* `marketing-skills` | `higgsfield` | `icons8` | `cloudflare` | `figma` | `chrome-devtools-mcp`

### Convenções no Vault
* **Localização sugerida:** `pipeline-desenvolvimento.md` na raiz do vault ou em `00-meta/`.
* **Atomicidade:** Cada skill ou ferramenta citada pode virar sua própria nota (ex.: `project-discovery-architect.md`) com parâmetros e exemplos reais.
* **Tags:** `#pipeline` `#workflow` `#second-brain` `#speckit` `#skills`
* **Rotina:** Crie um template `daily-dev-log.md` referenciando este pipeline e revise a tabela semanal todo domingo.
