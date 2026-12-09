# Catálogo de Skills, Plugins e Dependências — Claude Code

Este documento centraliza os comandos de instalação, categorização e exemplos de uso das **Skills**, **Plugins** e **dependências de execução** utilizadas no **Claude Code**. O objetivo deste guia é servir como referência rápida para replicar o ambiente de desenvolvimento, design, cibersegurança e automação em novas máquinas ou repositórios.

> **Como funcionam os dois métodos de instalação deste guia:**
> * **`npx skills add ...`**: Instala skills diretamente do GitHub ou repositórios compatíveis para a pasta `.claude/skills/` do projeto (use a flag `-g` no final para instalar globalmente em `~/.claude/skills/`).
> * **`claude plugin ...` ou `/plugin ...`**: Adiciona repositórios (*marketplaces*) e instala pacotes oficiais ou da comunidade no gerenciador nativo de plugins do Claude Code. Comandos com `/` são executados dentro do chat interativo do Claude Code; comandos iniciados com `claude plugin` rodam direto no terminal.

---

## Índice por Categoria

1. [UI/UX, Design Systems e Front-end](#1-uiux-design-systems-e-front-end)
2. [Engenharia de Software, Planejamento e Fluxo Agêntico](#2-engenharia-de-software-planejamento-e-fluxo-agêntico)
3. [Cibersegurança e Auditoria de Código](#3-cibersegurança-e-auditoria-de-código)
4. [Cloud, Backend e Infraestrutura](#4-cloud-backend-e-infraestrutura)
5. [Automação de Navegador e Testes E2E](#5-automação-de-navegador-e-testes-e2e)
6. [Geração de Mídia, Vídeo e IA Generativa](#6-geração-de-mídia-vídeo-e-ia-generativa)
7. [Documentos, Produtividade e Marketing](#7-documentos-produtividade-e-marketing)
8. [Instalação Rápida (Setup Completo)](#8-instalação-rápida-setup-completo)
9. [Comandos Úteis de Gerenciamento](#9-comandos-úteis-de-gerenciamento)

---

## 1. UI/UX, Design Systems e Front-end

### 1.1. UI/UX Pro Max (`ui-ux-pro-max`)
Fornece inteligência de design, hierarquia visual, paletas, tipografia e padrões de interface para construção de aplicações web e mobile profissionais.

* **Instalação (Terminal):**
```bash
npx skills add [https://github.com/nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) --skill ui-ux-pro-max
```
* **Como usar no Claude Code:**
```text
"Crie a estrutura visual e o layout responsivo desta página aplicando a skill ui-ux-pro-max."
```

---

### 1.2. Design an Interface (`design-an-interface`)
Skill criada por Matt Pocock focada em projetar interfaces limpas, intuitivas e bem estruturadas antes da implementação detalhada.

* **Instalação (Terminal):**
```bash
npx skills add [https://github.com/mattpocock/skills](https://github.com/mattpocock/skills) --skill design-an-interface
```
* **Como usar no Claude Code:**
```text
"Use a skill design-an-interface para planejar os componentes e a experiência de uso deste painel."
```

---

### 1.3. Extract Design System (`extract-design-system`)
Extrai tokens visuais (cores, espaçamentos, tipografia, bordas e padrões de componentes) a partir de interfaces ou referências existentes para documentar um Design System consistente.

* **Instalação (Terminal):**
```bash
npx skills add [https://github.com/arvindrk/extract-design-system](https://github.com/arvindrk/extract-design-system) --skill extract-design-system
```
* **Como usar no Claude Code:**
```text
"Analise os arquivos de estilo deste projeto com extract-design-system e gere um arquivo de design tokens padronizado."
```

---

### 1.4. shadcn/ui (`shadcn`)
Orienta o Claude Code na criação, customização e composição de componentes acessíveis seguindo a arquitetura oficial do `shadcn/ui`.

* **Instalação (Terminal):**
```bash
npx skills add [https://github.com/shadcn-ui/ui](https://github.com/shadcn-ui/ui) --skill shadcn
```
* **Como usar no Claude Code:**
```text
"Construa um formulário de cadastro com validação e feedback visual utilizando os padrões da skill shadcn."
```

---

### 1.5. Uizze (`uizze.sh`)
Conjunto de skills voltadas para aceleração de interfaces, estilização moderna e padrões rápidos de UI.

* **Instalação (Terminal):**
```bash
npx skills add [https://uizze.sh/](https://uizze.sh/)
```
* **Como usar no Claude Code:**
```text
"Refine o acabamento visual e os estados de hover/foco dos componentes usando as diretrizes da uizze."
```

---

### 1.6. Vercel Agent Skills (`vercel-labs/agent-skills`)
Pacote oficial da Vercel contendo boas práticas de React, Next.js, padrões de composição, acessibilidade e otimização de performance (*Core Web Vitals*).

* **Instalação (Terminal):**
```bash
npx skills add vercel-labs/agent-skills
```
* **Como usar no Claude Code:**
```text
"Revise a árvore de componentes e elimine re-renderizações desnecessárias aplicando as skills da vercel-labs."
```

---

## 2. Engenharia de Software, Planejamento e Fluxo Agêntico

### 2.1. Matt Pocock Official Skills (`mattpocock-skills`)
Coleção oficial de fluxos de engenharia de software (TDD, escrita de PRDs, arquitetura de planos de implementação e refatoração segura).

* **Instalação (Terminal):**
```bash
claude plugin install mattpocock-skills@claude-plugins-official
```
* **Como usar no Claude Code:**
```text
"Antes de escrever código, crie um plano estruturado de implementação e casos de teste usando mattpocock-skills."
```

---

### 2.2. Ponytail (`ponytail`)
Plugin voltado ao alinhamento de comportamento do agente, ajudando a estruturar regras de execução, perguntas prévias e restrições para evitar mudanças indesejadas no código.

* **Instalação (Dentro do Claude Code):**
```text
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail
```
* **Equivalente via Terminal:**
```bash
claude plugin marketplace add DietrichGebert/ponytail
claude plugin install ponytail@ponytail
```
* **Como usar no Claude Code:**
```text
"Ative o fluxo do ponytail para validar todas as premissas arquiteturais comigo antes de alterar os arquivos."
```

---

## 3. Cibersegurança e Auditoria de Código

### 3.1. Strix (`usestrix/strix`)
Skill especializada em AppSec, análise estática de vulnerabilidades (SAST), revisão de segurança baseada no OWASP Top 10 e remediação de falhas em código e APIs.

* **Instalação (Terminal):**
```bash
npx skills add usestrix/strix
```
* **Como usar no Claude Code:**
```text
"Execute uma auditoria completa de segurança nos endpoints de autenticação e banco de dados usando a skill strix."
```

---

## 4. Cloud, Backend e Infraestrutura

### 4.1. Cloudflare Skills (`cloudflare`)
Habilita conhecimento atualizado sobre Workers, Pages, D1 (SQLite na borda), KV, R2, Wrangler e configurações de segurança/rede na Cloudflare.

* **Instalação (Dentro do Claude Code):**
```text
/plugin marketplace add cloudflare/skills
/plugin install cloudflare@cloudflare
```
* **Equivalente via Terminal:**
```bash
claude plugin marketplace add cloudflare/skills
claude plugin install cloudflare@cloudflare
```
* **Como usar no Claude Code:**
```text
"Configure um Cloudflare Worker com binding para D1 e R2 seguindo as práticas do plugin cloudflare."
```

---

### 4.2. Firebase Skills (`firebase`)
Adiciona o marketplace oficial do Firebase com skills para Firestore, Authentication, Cloud Functions, Hosting e regras de segurança (*Security Rules*).

* **Instalação (Terminal):**
```bash
claude plugin marketplace add firebase/skills
claude plugin install firebase@firebase
```
* **Como usar no Claude Code:**
```text
"Escreva e valide as Firestore Security Rules garantindo isolamento total de dados por usuário."
```

---

## 5. Automação de Navegador e Testes E2E

### 5.1. Playwright Chromium (`playwright`)
Instala o binário do navegador **Chromium** gerenciado pelo Playwright. Essencial para rodar testes ponta a ponta (E2E), validação visual de layouts e permitir que o MCP do Playwright navegue e inspecione páginas localmente.

* **Instalação (Terminal):**
```bash
npx playwright install chromium
```
* **Comandos Úteis no Terminal:**
```bash
# Instalar também as dependências de sistema no Linux (útil no Arch/Ubuntu)
npx playwright install-deps chromium

# Rodar suíte de testes E2E em modo headless
npx playwright test
```

---

## 6. Geração de Mídia, Vídeo e IA Generativa

### 6.1. Hyperframes (`hyperframes`)
Plugin da HeyGen para criação, composição e renderização de vídeos programáticos e animações baseadas em código e HTML.

* **Instalação (Terminal):**
```bash
claude plugin marketplace add heygen-com/hyperframes
claude plugin install hyperframes@hyperframes
```
* **Como usar no Claude Code:**
```text
"Crie uma composição de vídeo animado de apresentação do produto utilizando o plugin hyperframes."
```

---

### 6.2. Higgsfield AI (`higgsfield`)
Integração com as skills da Higgsfield AI para geração e controle de vídeos e ativos visuais cinematográficos diretamente pelo fluxo do Claude Code.

* **Instalação (Dentro do Claude Code):**
```text
/plugin marketplace add higgsfield-ai/skills
/plugin install higgsfield@higgsfield
```
* **Equivalente via Terminal:**
```bash
claude plugin marketplace add higgsfield-ai/skills
claude plugin install higgsfield@higgsfield
```
* **Como usar no Claude Code:**
```text
"Gere prompts estruturados e configure o pipeline de mídia usando a skill higgsfield."
```

---

### 6.3. Inference.sh Skills (`inference-sh/skills`)
Coleção de skills para conectar pipelines de inferência de modelos de IA, geração de mídia e automações baseadas em APIs de modelos generativos.

* **Instalação (Terminal):**
```bash
npx skills add inference-sh/skills
```
* **Como usar no Claude Code:**
```text
"Estruture um fluxo de geração automatizada de mídia integrando as ferramentas da inference-sh."
```

---

## 7. Documentos, Produtividade e Marketing

### 7.1. PDF Skill (`pdf` — Anthropic Official)
Skill oficial da Anthropic para leitura estruturada, extração de tabelas, preenchimento, merge e geração programática de documentos PDF.

* **Instalação (Terminal):**
```bash
npx skills add [https://github.com/anthropics/skills](https://github.com/anthropics/skills) --skill pdf
```
* **Como usar no Claude Code:**
```text
"Extraia todos os dados tabulares deste relatório em PDF e gere um resumo estruturado em Markdown."
```

---

### 7.2. Marketing Skills (`marketing-skills`)
Pacote de skills focado em crescimento, copywriting, otimização de conversão (CRO), estruturação de landing pages, SEO e estratégia de lançamento.

* **Instalação (Dentro do Claude Code):**
```text
/plugin marketplace add coreyhaines31/marketingskills
/plugin install marketing-skills
```
* **Equivalente via Terminal:**
```bash
claude plugin marketplace add coreyhaines31/marketingskills
claude plugin install marketing-skills@marketingskills
```
* **Como usar no Claude Code:**
```text
"Revise a copy da hero section e os CTAs desta landing page aplicando técnicas de CRO da marketing-skills."
```

---

## 8. Instalação Rápida (Setup Completo)

Copie e execute o bloco abaixo no terminal para instalar todas as **Skills**, **Marketplaces/Plugins** e o **Chromium** de uma só vez:

```bash
# 1. Skills via npx skills
npx skills add vercel-labs/agent-skills
npx skills add usestrix/strix
npx skills add [https://github.com/arvindrk/extract-design-system](https://github.com/arvindrk/extract-design-system) --skill extract-design-system
npx skills add [https://github.com/nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) --skill ui-ux-pro-max
npx skills add inference-sh/skills
npx skills add [https://github.com/mattpocock/skills](https://github.com/mattpocock/skills) --skill design-an-interface
npx skills add [https://github.com/shadcn-ui/ui](https://github.com/shadcn-ui/ui) --skill shadcn
npx skills add [https://github.com/anthropics/skills](https://github.com/anthropics/skills) --skill pdf
npx skills add [https://uizze.sh/](https://uizze.sh/)

# 2. Marketplaces e Plugins via Claude CLI
claude plugin install mattpocock-skills@claude-plugins-official
claude plugin marketplace add firebase/skills
claude plugin marketplace add DietrichGebert/ponytail
claude plugin install ponytail@ponytail
claude plugin marketplace add cloudflare/skills
claude plugin install cloudflare@cloudflare
claude plugin marketplace add coreyhaines31/marketingskills
claude plugin install marketing-skills@marketingskills
claude plugin marketplace add heygen-com/hyperframes
claude plugin install hyperframes@hyperframes
claude plugin marketplace add higgsfield-ai/skills
claude plugin install higgsfield@higgsfield

# 3. Dependência de Navegador (Playwright)
npx playwright install chromium
```

---

## 9. Comandos Úteis de Gerenciamento

### No Terminal (Shell)
```bash
# Listar todas as skills instaladas no projeto ou globalmente
npx skills list

# Verificar e atualizar skills instaladas via npx
npx skills check
npx skills update

# Instalar uma skill globalmente (disponível em todos os repositórios)
npx skills add <repositorio> -g

# Gerenciar plugins pelo CLI
claude plugin list
claude plugin marketplace list
claude plugin update <nome-do-plugin>
claude plugin uninstall <nome-do-plugin>
```

### Dentro do Claude Code (Comandos Interativos `/`)
```text
/plugin                    # Abre o menu visual para ativar, desativar ou remover plugins
/plugin marketplace update # Atualiza todos os catálogos de marketplaces cadastrados
/skills                    # Lista as skills carregadas e disponíveis na sessão atual
/mcp                       # Verifica o status de conexão dos servidores MCP ativos
/context                   # Exibe o consumo atual da janela de contexto (tokens por skill/MCP)
```
