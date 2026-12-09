# 📐 Spec Kit — Spec-Driven Development (Claude Code CLI)

> Guia operacional completo do **Spec Kit** integrado ao **Claude Code CLI**, aplicando *Spec-Driven Development* (Desenvolvimento Orientado a Especificações) para travar regras arquiteturais, requisitos de produto e tarefas técnicas antes de gerar qualquer linha de código.

* **Categoria:** Vibe Coding / Engenharia Orientada a Especificações (SDD)
* **Ferramenta alvo:** Spec Kit (`specify-cli`) + Claude Code CLI
* **Plataformas:** Windows (PowerShell) | Linux (Bash / Zsh)
* **Arquivo de referência:** `vibe-coding/speckit-workflow.md`

---

## 📋 Visão Geral do Fluxo (SDD)

O **Spec Kit** substitui o desenvolvimento improvisado por uma cadeia determinística de arquivos Markdown. Cada comando gera um artefato que atua como **memória persistente e restrição rígida** para a etapa seguinte:

```mermaid
flowchart TD
    Init["0. Preparação\nspecify init . --ai claude"] --> Const["1. /speckit-constitution\n(constitution.md — Leis e Stack)"]
    Const --> Spec["2. /speckit-specify\n(spec.md — Produto e Regras)"]
    Spec -.-> Clarify{{"🔍 /speckit-clarify\n(Sanar Ambiguidades)"}}
    Clarify -.-> Plan
    Spec --> Plan["3. /speckit-plan\n(plan.md — Arquitetura e Dados)"]
    Plan -.-> Check{{"✅ /speckit-checklist\n(Segurança e Edge Cases)"}}
    Check -.-> Tasks
    Plan --> Tasks["4. /speckit-tasks\n(tasks.md — Tarefas Atômicas)"]
    Tasks -.-> Analyze{{"⚖️ /speckit-analyze\n(Auditoria Cruzada)"}}
    Analyze -.-> Impl
    Tasks --> Impl["5. /speckit-implement\n(Execução Sequencial do Código)"]
    Impl --> Conv["6. /speckit-converge\n(Auditoria de Lacunas vs. spec.md)"]
    Conv -. "Pendências encontradas" .-> Tasks
    Conv --> Next(["🚀 Próxima Feature: Voltar para /speckit-specify"])
```

---

## ⚙️ 1. Preparação no Terminal

> **Pré-requisito:** Certifique-se de ter o `specify-cli` instalado globalmente (ex.: `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git`) e o **Claude Code CLI** (`claude`) autenticado.

Antes de iniciar o fluxo criativo, entre na pasta raiz do projeto e inicialize os templates do Spec Kit apontando para o Claude Code:

### 🪟 Windows (PowerShell)
```powershell
# 1. Acesse a pasta do projeto (use aspas duplas se houver espaços no caminho)
cd "C:\Caminho\Para\Seu-Projeto"

# 2. Inicialize o Spec Kit vinculando os templates ao Claude Code e scripts PowerShell
specify init . --ai claude --script ps

# 3. Abra a sessão interativa do Claude Code CLI na raiz do repositório
claude
```

### 🐧 Linux (Bash / Zsh)
```bash
# 1. Acesse a pasta do projeto
cd ~/Projetos/seu-projeto

# 2. Inicialize o Spec Kit vinculando os templates ao Claude Code e scripts Shell
specify init . --ai claude --script sh

# 3. Abra a sessão interativa do Claude Code CLI na raiz do repositório
claude
```

> **Nota sobre sintaxe dos comandos:** Dependendo da versão dos templates instalada no seu projeto, os slash commands do Spec Kit podem usar hífen (`/speckit-specify`) ou ponto (`/speckit.specify`).

---

## 🚀 2. Fluxo Principal (Passo a Passo Obrigatório)

Dentro da sessão interativa do **Claude Code**, execute os comandos na sequência exata abaixo:

### 1. `/speckit-constitution` — Definir as leis do projeto
* **O que faz:** Estabelece os princípios imutáveis do repositório: stack tecnológica, padrões de código, regras de segurança, estilo visual e restrições explícitas (o que a IA é proibida de fazer).
* **Arquivo gerado:** `constitution.md` (em `.specify/memory/constitution.md`).
* **Exemplo de uso:**
```text
/speckit-constitution Defina a constituição deste projeto:
- Stack: Astro, TypeScript estrito e Motion para animações (não usar JavaScript puro).
- Arquitetura: Componentes modulares, foco em performance e responsividade.
- Segurança: Validação rigorosa de entradas e zero exposição de dados sensíveis.
```

---

### 2. `/speckit-specify` — Especificar o que será construído
* **O que faz:** Descreve o produto sob a ótica do usuário e das regras de negócio (funcionalidades, telas, fluxos, entradas e saídas), sem entrar ainda em detalhes de banco de dados ou implementação.
* **Arquivo gerado:** `spec.md` (dentro de `specs/###-nome-da-feature/`).
* **Exemplo de uso:**
```text
/speckit-specify Crie a especificação funcional de um sistema web onde o usuário preenche um questionário interativo sobre a infraestrutura da empresa e recebe um relatório visual com nível de risco e recomendações práticas.
```

---

### 3. `/speckit-plan` — Desenhar como será construído
* **O que faz:** Lê o `spec.md` e o `constitution.md` para desenhar o plano de engenharia: estrutura de diretórios, modelos de dados, contratos de API, dependências permitidas e fluxo técnico.
* **Arquivo gerado:** `plan.md` (e documentos técnicos auxiliares da feature).
* **Exemplo de uso:**
```text
/speckit-plan Gere o plano técnico de implementação respeitando a stack definida na constitution, detalhando a árvore de pastas, componentes principais e estrutura dos dados do diagnóstico.
```

---

### 4. `/speckit-tasks` — Quebrar o plano em tarefas executáveis
* **O que faz:** Fatia toda a arquitetura do `plan.md` em uma lista sequencial, atômica e ordenada de tarefas técnicas (setup, componentes base, lógica, integração e testes).
* **Arquivo gerado:** `tasks.md`.
* **Exemplo de uso:**
```text
/speckit-tasks Divida o plano técnico em tarefas pequenas, independentes e ordenadas por dependência de execução.
```

---

### 5. `/speckit-implement` — Escrever o código
* **O que faz:** O agente lê `constitution.md`, `spec.md`, `plan.md` e `tasks.md`, executa cada tarefa passo a passo criando ou editando os arquivos do projeto e marca o progresso (`[x]`) conforme conclui.
* **Exemplo de uso:**
```text
/speckit-implement Execute as tarefas do tasks.md em ordem, seguindo estritamente as regras da constitution.
```

> **💡 Dica prática de contexto:** Se o projeto for grande, peça para implementar por blocos (ex.: *"Execute apenas as tarefas da Fase 1 e pare para eu revisar"*). Isso evita degradar a janela de contexto de uma só vez e facilita o review incremental.

---

### 6. `/speckit-converge` — Auditar e fechar lacunas
* **O que faz:** Analisa o código que já existe no repositório, compara ponto a ponto com o que foi prometido no `spec.md` e acrescenta automaticamente no `tasks.md` qualquer funcionalidade ou requisito que tenha ficado incompleto ou pendente.
* **Exemplo de uso:**
```text
/speckit-converge Avalie a base de código atual em relação à especificação e adicione as tarefas restantes para concluir o escopo.
```

---

## 🔍 3. Skills de Refinamento (Portões de Qualidade)

Entre as etapas principais, o Spec Kit oferece três comandos opcionais de controle de qualidade que evitam alucinações, falhas de segurança e retrabalho:

| Comando | Momento Ideal | O que faz na prática |
| :--- | :--- | :--- |
| **`/speckit-clarify`** | Entre `/speckit-specify` e `/speckit-plan` | Identifica lacunas ou ambiguidades na ideia e faz perguntas objetivas (ex.: *"Os relatórios precisam ser exportados em PDF ou apenas exibidos em tela?"*) antes de desenhar a arquitetura. |
| **`/speckit-checklist`** | Logo após `/speckit-plan` | Gera listas de verificação para validar se o plano técnico cobriu segurança, casos de borda (*edge cases*), acessibilidade e requisitos não funcionais. |
| **`/speckit-analyze`** | Entre `/speckit-tasks` e `/speckit-implement` | Realiza uma auditoria cruzada entre `constitution.md`, `spec.md`, `plan.md` e `tasks.md` para apontar contradições (ex.: uma task tentando instalar uma biblioteca proibida na constituição) antes de codar. |

---

## 🔄 4. Como Evoluir o Projeto Depois da Primeira Versão

Após entregar o MVP ou a primeira versão funcional:

1. **Não rode `specify init` novamente** e **não reescreva o `constitution.md`** (a menos que haja mudança estrutural de stack ou arquitetura).
2. Para adicionar qualquer nova funcionalidade, inicie um novo ciclo isolado descrevendo apenas a nova feature:

```text
/speckit-specify  →  /speckit-clarify  →  /speckit-plan  →  /speckit-tasks  →  /speckit-analyze  →  /speckit-implement  →  /speckit-converge
```

---

## ⚡ Cheat Sheet Rápido

| Ordem | Comando | Artefato / Saída | Papel no Fluxo |
| :---: | :--- | :--- | :--- |
| **0** | `specify init . --ai claude` | `.specify/` | Inicializa templates e integração com Claude Code |
| **1** | `/speckit-constitution` | `constitution.md` | Trava stack, regras e restrições imutáveis |
| **2** | `/speckit-specify` | `spec.md` | Define requisitos funcionais e regras de negócio |
| **2.5** | `/speckit-clarify` | *(Atualiza `spec.md`)* | Elimina ambiguidades antes da arquitetura |
| **3** | `/speckit-plan` | `plan.md` | Define pastas, modelos de dados e contratos |
| **3.5** | `/speckit-checklist` | `checklist.md` | Valida segurança, bordas e requisitos não funcionais |
| **4** | `/speckit-tasks` | `tasks.md` | Quebra o plano em tarefas atômicas ordenadas |
| **4.5** | `/speckit-analyze` | *(Relatório de auditoria)* | Verifica coerência entre todos os documentos |
| **5** | `/speckit-implement` | Código-fonte | Implementa tarefa por tarefa obedecendo às regras |
| **6** | `/speckit-converge` | *(Atualiza `tasks.md`)* | Audita o código final contra o escopo prometido |
