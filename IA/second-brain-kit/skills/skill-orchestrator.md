# 🎯 Skill Orchestrator — Vibe Coding (Claude Code)

> **Planejador de Sprint:** Skill do `second-brain-kit` responsável por transformar especificações técnicas (`tasks.md`) em um plano de execução orquestrado (`execution_plan.md`), com grafo de dependências (DAG) e prompts XML contextualizados para execução sequencial e paralela.

* **Categoria:** Vibe Coding / Orquestração de Agentes / Second-Brain-Kit
* **Ferramenta alvo:** Claude Code CLI (Multiplataforma: Arch Linux & Windows)
* **Posição no pipeline:** **DEPOIS** do SpecKit (`/speckit.tasks`) — **ANTES** da execução de código
* **Última atualização:** `2026-11-22`

---

## 📊 Posição Exata no Pipeline Padrão

O `skill-orchestrator` atua como a ponte entre o planejamento estruturado (SpecKit) e a execução especializada por múltiplas skills:

```mermaid
flowchart LR
    subgraph S1["1. Descoberta"]
        DA["project-discovery-architect\n(brainstorms.md)"]
    end

    subgraph S2["2. Arquitetura & Vault"]
        AP["second-brain-autopilot\n(32 arquivos + constitution.md)"]
    end

    subgraph S3["3. Especificação (SpecKit)"]
        SK["/speckit.specify\n→ /speckit.plan\n→ /speckit.tasks (tasks.md)"]
    end

    subgraph S4["4. Orquestração (VOCÊ ESTÁ AQUI)"]
        SO["🎯 skill-orchestrator\n(execution_plan.md +\n21 skill_prompts/*.xml + DAG)"]
    end

    subgraph S5["5. Execução"]
        EX["Execução Paralela / Sequencial\n(parallel_groups + copy/paste XML)"]
    end

    S1 --> S2 --> S3 --> S4 --> S5
```

### Detalhamento das 5 Etapas do Fluxo

1. **`project-discovery-architect`** $\rightarrow$ Gera `brainstorms.md` a partir da ideia bruta.
2. **`second-brain-autopilot`** $\rightarrow$ Estrutura os `32 arquivos` base e `.specify/memory/constitution.md`.
3. **`/speckit.specify` $\rightarrow$ `/speckit.plan` $\rightarrow$ `/speckit.tasks`** $\rightarrow$ Gera `tasks.md` (lista granular de tarefas executáveis).
4. **🎯 `skill-orchestrator`** $\leftarrow$ **Etapa atual:**
   * **Input:** `tasks.md` + brief do projeto/feature.
   * **Output:** `execution_plan.md` + `21 skill_prompts/*.xml` + DAG de dependências.
5. **Execução paralela/sequencial dos `skill_prompts`** $\rightarrow$ Execução guiada conforme `execution_plan.md` e `parallel_groups`.

---

## ⚙️ Pré-requisitos e Artefatos de Entrada

Antes de invocar o `skill-orchestrator` no Claude Code, certifique-se de que o workspace contém:

* **Skill instalada:** `skill-orchestrator` presente no diretório de skills do Claude Code (`~/.claude/skills/` ou `.claude/skills/` do projeto).
* **Arquivos de contexto obrigatórios:**
  * `brainstorms.md` (escopo e decisões de descoberta)
  * `.specify/memory/constitution.md` (regras arquiteturais, stack e restrições do projeto)
  * `specs/<nome-da-spec>/tasks.md` (gerado previamente via `/speckit.tasks`)

---

## 🚀 Como Invocar no Kickoff de Cada Feature / Sprint

No terminal, dentro do diretório do projeto com o Claude Code ativo e o `tasks.md` já gerado:

```bash
# Exemplo de kickoff para uma feature completa
/skill skill-orchestrator "Implementar tasks.md da spec 003-auth: auth magic link, onboarding, billing webhook"
```

### O que a Skill Faz Automaticamente (5 Passos)

1. **Ingestão de contexto:** Lê `tasks.md` + `brainstorms.md` + `constitution.md`.
2. **Matching de especialidades:** Avalia e pontua as **21 skills** disponíveis, selecionando apenas aquelas com **score ≥ 40**.
3. **Resolução de dependências (DAG):** Monta o grafo acíclico dirigido definindo o que precisa rodar antes e o que pode rodar em paralelo (ex.: `frontend-design` $\rightarrow$ `prompt-designer-digital`).
4. **Geração de prompts isolados:** Cria até **21 arquivos XML** em `skill_prompts/*.xml`, já preenchidos com tags `<previous_context>` e critérios de aceite específicos de cada etapa.
5. **Plano mestre:** Entrega o `execution_plan.md` contendo a ordem exata de execução, os grupos de paralelismo (`parallel_groups`) e os checkpoints de validação.

---

## 📅 Casos de Uso na Prática (Dia a Dia)

| Momento | Comando no Claude Code |
| :--- | :--- |
| **Nova feature** *(após `/speckit.tasks`)* | `/skill skill-orchestrator "brief da feature"` |
| **Bug fix complexo** | `/skill skill-orchestrator "Fix: memory leak no worker X — logs em logs/error.log"` |
| **Refactor arquitetural** | `/skill skill-orchestrator "Migrar API REST → tRPC + DOs, tasks em specs/012-migration"` |

---

## ❌ Onde NÃO Usar

Evite acionar o `skill-orchestrator` fora da janela de planejamento de sprint; utilize a ferramenta específica para cada fase:

| Situação | Use em vez disso |
| :--- | :--- |
| **Discovery inicial** *(ideia bruta sem escopo)* | `project-discovery-architect` |
| **Preencher vault / estrutura do zero** | `second-brain-autopilot` |
| **Gerar spec, plano técnico ou lista de tasks** | `/speckit.specify`, `/speckit.plan`, `/speckit.tasks` |
| **Code review ou auditoria de segurança** | `code-review` / `claude-security` |

---

## 🔄 Fluxo Pós-Orquestração (Executando o `execution_plan.md`)

Após o `skill-orchestrator` finalizar a geração dos artefatos:

1. **Abra o `execution_plan.md`** para visualizar os blocos sequenciais e os `parallel_groups`.
2. **Para tarefas sequenciais:** Copie o conteúdo do arquivo `skill_prompts/01-*.xml` correspondente e cole na sessão do Claude Code, aguardando a conclusão antes de passar para o próximo nó do DAG.
3. **Para tarefas em `parallel_groups`:** Abra abas/sessões paralelas do Claude Code (ex.: em painéis divididos no terminal ou instâncias isoladas) e execute simultaneamente todos os prompts XML pertencentes ao mesmo grupo paralelo, pois eles não possuem dependências bloqueantes entre si.

---

## 💡 Resumo Direto

> Rode `/speckit.tasks` $\rightarrow$ gere `tasks.md` $\rightarrow$ aí sim execute `/skill skill-orchestrator "seu brief"`.
>
> Ele atua como o **"planejador de sprint"** que transforma tarefas estáticas em uma linha de montagem coordenada de skills.

---

## 🔗 Links Relacionados (Arquitetura Second-Brain-Kit)

* `project-discovery-architect` — Fase 1: Descoberta e geração do `brainstorms.md`
* `second-brain-autopilot` — Fase 2: Estruturação dos 32 arquivos base e `constitution.md`
* `speckit.specify` / `speckit.plan` / `speckit.tasks` — Fase 3: Especificação e quebra em tarefas
* `pipeline-desenvolvimento` — Visão macro do fluxo de Vibe Coding
* `arquitetura-190-skills-fora-dev` — Catálogo e taxonomia completa das skills do ecossistema
