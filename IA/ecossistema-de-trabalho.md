# Ecossistema Claude Code — Skills, MCPs, Plugins e Fluxos de Trabalho

Documentação centralizada da arquitetura de IA, ferramentas de contexto, stacks especializadas por domínio e protocolos de execução utilizados no dia a dia de desenvolvimento e cibersegurança.

> **Legenda de Status no Inventário:**
> * `[x]` Ferramenta mapeada / ativa no fluxo
> * `[ ]` Backlog / pendente de instalação ou teste (`X` na nota original)

---

## 1. Inventário Geral de Ferramentas

### 1.1. Skills (Especialidades e Comportamentos)

#### Orquestração, Setup e Boas Práticas
* [x] **OmniRoute** — Roteamento e gerenciamento de chamadas/APIs de IA
* [x] **Claude Code Setup** — Configuração e padronização do ambiente CLI
* [x] **Find-Skill** — Descoberta e recomendação de skills instaladas ou disponíveis
* [x] **Andrej Karpathy Skills** — Diretrizes sobre o que não fazer e o que perguntar antes de codar ([Repositório GitHub](https://github.com/multica-ai/andrej-karpathy-skills))
* [x] **Ponytail** — Boas práticas e refinamento de comportamento do agente

#### Front-end, UI/UX e Performance Web
* [x] **UI/UX Pro Max Skill** — Identidade visual, hierarquia e estrutura de telas
* [x] **Front End Designer** — Arquitetura e estilização de interfaces
* [x] **Framer Motion** — Animações fluidas, gestos, layout e transições (`gestures`, `layout`, `react`, `scroll`, `variants`)
* [x] **shadcn/ui** — Estruturação de componentes modernos e acessíveis
* [x] **Web Accessibility** — Conformidade com diretrizes WCAG
* [x] **Web Design Guidelines** — Boas práticas visuais e estruturais
* [x] **Core Web Vitals** — Otimização de carregamento e estabilidade visual
* [x] **SEO Audit** — Auditoria de semântica, metadados e indexação

#### Planejamento, Revisão e Controle de Execução
* [x] **Claude Superpowers** — Brainstorming estruturado e arquitetura de soluções
* [x] **Code Review** — Revisão técnica linha a linha de código e patches
* [ ] **Headroom** — Gerenciamento de margem/contexto
* [ ] **Task Observer** — Monitoramento de progresso em tarefas longas

#### Cibersegurança e Auditoria
* [x] **Security Review** — Auditoria de código, fluxos de autenticação e endpoints
* [x] **Strix** — Análise estática de vulnerabilidades e testes ofensivos/defensivos

#### Memória e Economia de Tokens
* [x] **Claude-MEM** — Memória persistente de decisões arquiteturais entre sessões
* [ ] **Cavemen** *(GitHub)* — Compressão agressiva de saída (sem floreios)
* [ ] **RTK AI** *(GitHub)* — Otimização e redução de consumo de tokens
* [ ] **Code Review Graph** *(GitHub)* — Mapeamento em grafo para revisões eficientes
* [ ] **Context Mode** *(GitHub)* — Otimização de janela de contexto
* [ ] **Claude Token Optimizer** *(GitHub)* — Controle de gastos de tokens em arquivos longos

#### Multi-Agentes, Bibliotecas e Infraestrutura
* [x] **Ruflo** *(GitHub)* — Orquestração autônoma de enxames (*swarms*) de agentes
* [ ] **Stack** *(GitHub)* — Encadeamento de múltiplos agentes especializados
* [x] **Context7** — Consulta a documentações atualizadas de linguagens e frameworks
* [x] **Supabase** — Integração com banco de dados, Auth e RLS
* [x] **Vercel** — Deploy e otimização de aplicações web
* [x] **Open WA** — Automação e integração com WhatsApp

---

### 1.2. Servidores MCP (Model Context Protocol)

| Categoria | MCP | Função Principal | Status |
| :--- | :--- | :--- | :---: |
| **Pesquisa & Web** | **Perplexity MCP** | Pesquisas em tempo real, CVEs e documentações recentes | Ativo |
| **Pesquisa & Web** | **Firecrawl MCP** | Varredura de sites (*web scraping*) e injeção limpa no contexto | Backlog |
| **Navegador & UI** | **21st.dev MCP** | Geração e importação de componentes e padrões de sites | Ativo |
| **Navegador & UI** | **Playwright MCP** | Controle total do navegador, testes E2E e validação responsiva | Ativo |
| **Navegador & UI** | **Chrome MCP** | Inspeção da DOM, rede e interação direta no navegador Chrome | Backlog |
| **Contexto & Roteamento** | **Context7** | Documentação técnica atualizada sob demanda | Ativo |
| **Contexto & Roteamento** | **MCP Switch** | Alternância rápida entre conjuntos de servidores MCP | Ativo |
| **Mídia** | **Glif MCP** | Geração de imagens, ilustrações e vídeos integrados ao fluxo | Backlog |
| **Código & Sistema** | **GitHub MCP** | Versionamento, criação de branches, PRs e commits | Backlog |
| **Código & Sistema** | **Filesystem MCP** | Leitura, criação e organização controlada de arquivos locais | Backlog |
| **Infra & Dados** | **Docker MCP** | Subida de containers isolados para testes e laboratórios | Backlog |
| **Infra & Dados** | **Supabase MCP** | Gerenciamento direto de tabelas, queries e políticas no Supabase | Backlog |
| **Infra & Dados** | **PostgreSQL / SQLite MCP** | Manipulação de bancos de dados relacionais locais ou remotos | Backlog |
| **Infra & Dados** | **Vercel MCP** | Deploy e gestão de projetos diretamente pelo terminal | Backlog |

---

### 1.3. Plugins Instalados (Status no CLI)

* **Ativos:** `claude-code-setup`, `21st`, `chrome-dev`, `Strix`, `Front end Designer`, `UI UX pro max skill`
* **Desativados / Pendentes:** `OmniRoute` *(marcado para revisão)*
* **Em Estudo (Aprender):** `claude-code-profile`, `claude-code-switch`

---

### 1.4. Backlog de Skills para Criar

* [ ] **AppSec / Secure Coding** — Padrões de codificação segura por linguagem
* [ ] **Dependency Audit & Software Supply Chain** — Auditoria de pacotes e dependências
* [ ] **Infrastructure as Code (IaC)** — Segurança para Terraform e Ansible
* [ ] **Advanced CLI & Bash Automation Patterns** — Padrões avançados de automação em shell

---

## 2. Arquitetura de Ativação (Claude Code + Spec-Kit)

Para manter o terminal rápido e evitar conflitos de instrução, o ambiente é dividido entre uma **base permanente** e **especialistas ativados sob demanda** (via tecla `Espaço` no seletor ou invocação direta).

### Stack Principal (Sempre Ativa)
Opera o ciclo de vida do **Spec-Kit**, estrutura a interface e mantém a documentação sincronizada:
* **Gestão de Contexto e Repositório:** `claude-code-setup`, `claude-mcp`, `context7` e `mcp-search`.
* **Documentação Contínua (`claude-md-management`):** Conecta os artefatos do Spec-Kit (`spec.md`, `tasks.md`) aos dashboards de DEV e Faculdade no Obsidian.
* **Base Visual (`ui-ux-pro-max`):** Traduz a arquitetura visual (Figma) para a estrutura inicial de código antes da lógica de negócios.

### Skills Sob Demanda (Ativação Pontual)
* **Refinamento Visual e Interatividade:** `framer-motion-gestures`, `framer-motion-layout`, `framer-motion-react`, `framer-motion-scroll`, `framer-motion-variants` *(ativar após a tela base estar funcional)*.
* **Blindagem e Auditoria (Cyber):** `api-security-testing`, `owasp-top-10-testing`, `penetration-testing-with-strix`, `security-review`, `find-security-vulnerabilities-in-code` *(ativar na revisão final de APIs e código)*.
* **Deploy e Performance:** `deploy-to-vercel`, `vercel-optimize`, `core-web-vitals`, `seo-audit` *(ativar quando o checklist do Spec-Kit estiver zerado)*.
* **Testes Automatizados (E2E):** `playwright` *(ativar após implementar fluxos críticos como login e painéis)*.
* **Refatoração e Padronização:** `vercel-react-best-practices`, `web-design-guidelines`, `writing-guidelines` *(ativar para limpeza arquitetural e padronização de docs)*.

---

## 3. Stacks Especializadas por Projeto

### 3.1. Stack Web Designer (Criação de Sites)

> **Regra de Ouro:** Ative apenas **uma** skill principal de design (`UI/UX Pro Max` **ou** `Front End Designer`) para evitar regras visuais conflitantes.

* **Skills Ativas:**
  1. **Design Base:** `UI/UX Pro Max Skill` *ou* `Front End Designer`
  2. **Componentes & Movimento:** `shadcn-ui` + `Framer Motion`
  3. **Qualidade Técnica:** `web-accessibility` + `core-web-vitals`
  4. **Memória & Tokens:** `Claude-MEM` + `Claude Token Optimizer` *(ou `rtk ai`)*
* **MCPs Ativos:**
  1. **Referências & Docs:** `21st.dev MCP` + `Perplexity MCP`
  2. **Validação Visual:** `Playwright MCP` *(ou `Chrome MCP`)*
  3. **Backend & Mídia:** `Supabase MCP` *(ou `PostgreSQL/SQLite`)* + `Glif MCP`
  4. **Código & Deploy:** `Filesystem MCP` + `GitHub MCP` + `Vercel MCP`

---

### 3.2. Stack Cybersecurity & Pentest

> **Isolamento de Ambiente:** Ao abrir o terminal para auditorias ou criação de exploits, carregue **apenas** estas pastas de skills no diretório de trabalho para manter o agente estritamente técnico e cirúrgico.

* **Skills Ativas:**
  1. **Auditoria & Varredura:** `Security Review` + `Strix`
  2. **Revisão & Escopo:** `Code Review` + `Task Observer`
  3. **Memória de Alvo & Compressão:** `Claude-MEM` + `Context Mode` *(ou `cavemen` — essencial para comprimir logs extensos)*
  4. **Orquestração:** `Ruflo` *(ou `Stack` — encadeamento: Reconhecimento -> Enumeração -> Análise -> Relatório)*
* **MCPs Ativos (6 Essenciais):**
  1. **Threat Intel & Recon:** `Perplexity MCP` (CVEs recentes) + `Firecrawl MCP` (mapeamento de superfície web autorizada)
  2. **Isolamento & Arquivos:** `Docker MCP` (containers descartáveis para testes) + `Filesystem MCP` (wordlists e relatórios)
  3. **Web App Testing:** `Playwright MCP` *(ou `Chrome MCP` — testes de XSS, headers HTTP, cookies e formulários)*
  4. **Versionamento:** `GitHub MCP`

---

### 3.3. Stack Automação, IA e Inovação

* **Skills Ativas:**
  1. **Orquestração:** `omniroute` + `Ruflo` *(ou `Stack`)*
  2. **Arquitetura & Execução:** `Claude Superpowers` + `Task Observer`
  3. **Memória & Setup:** `Claude-MEM` + `Claude Code Setup`
  4. **Economia de Tokens:** `rtk ai` *(ou `cavemen` — vital para lidar com logs massivos e payloads JSON)*
* **MCPs Ativos:**
  1. **Coleta de Dados:** `Perplexity MCP` + `Firecrawl MCP`
  2. **Geração de Mídia:** `Glif MCP`
  3. **Arquivos & Persistência:** `Filesystem MCP` + `PostgreSQL / SQLite MCP`
  4. **Versionamento:** `GitHub MCP`

---

### 3.4. Stack Banco de Dados

* *(Seção reservada para documentação futura de modelagem, migrations e tuning de queries).*

---

## 4. Fluxo de Desenvolvimento em 6 Fases

1. **Fase 1 — Configuração, Contexto e Arquitetura:**
   * Utilize `claude-md-management` e `remember` para registrar decisões arquiteturais no Obsidian.
   * Use `mcp-search` e `perplexity-computer` para validar documentações antes de gerar código, e `gitkraken-hooks` para orquestrar commits visuais.
2. **Fase 2 — UI/UX e Design System:**
   * Invoque `web-design-guidelines`, `ui-ux-pro-max` e `frontend-design` para converter protótipos do Figma em diretrizes de componentes acessíveis.
3. **Fase 3 — Desenvolvimento e Codificação (React / Next.js):**
   * Aplique `vercel-react-best-practices`, `vercel-composition-patterns` e `vercel-react-native-skills`.
   * Adicione microinterações com o pacote `Framer Motion` e componentes via `21st`.
4. **Fase 4 — Auditoria de Segurança (Pentesting e Revisão):**
   * Execute varredura inicial com `security-review` e `find-security-vulnerabilities-in-code`.
   * Aprofunde com `owasp-top-10-testing`, `api-security-testing` e `web-app-penetration-testing`.
   * Automatize correções e varreduras com `ci-security-scanning-with-strix`, `managed-pentesting-with-strix`, `penetration-testing-with-strix` e `fix-security-vulnerabilities-with-strix`.
5. **Fase 5 — Otimização, SEO e Debugging:**
   * Audite performance com `core-web-vitals` e `vercel-optimize`; revise semântica com `seo-audit` e `writing-guidelines`.
   * Inspecione DOM e rede com `chrome-devtools` e finalize com `code-review`.
6. **Fase 6 — Deploy e Infraestrutura:**
   * Publique em produção utilizando `deploy-to-vercel` e `vercel-cli-with-tokens`.

---

## 5. Como Invocar Ferramentas no Claude Code

1. **Skills:**
   * **Invocação Explícita:** Cite o nome da skill diretamente no prompt.
     * *Exemplo:* `"Revise o componente Button.tsx aplicando as regras da skill vercel-react-best-practices."`
     * *Exemplo:* `"Analise a arquitetura de autenticação usando a skill owasp-top-10-testing."`
   * **Invocação Implícita:** Descreva a intenção naturalmente (ex.: pedir animações de scroll aciona o Framer Motion) ou consulte `find-skills` perguntando quais skills estão disponíveis para a tarefa.
2. **MCPs (Model Context Protocol):**
   * Funcionam como servidores de contexto sob demanda; basta solicitar a ação correspondente.
   * *Exemplo:* `"Busque as últimas atualizações do React 19 usando o mcp-search e resuma os pontos principais."`
3. **Plugins:**
   * Expandem os comandos do CLI. Podem ser acionados via comandos de barra (`/`) no terminal do Claude Code ou deixados ativos globalmente (como o `claude-md-management`).

---

## 6. Orquestração Autônoma com Ruflo (Swarms)

O **Ruflo** transforma o terminal em uma sala de operações multi-agente para resolver problemas abertos sem microgerenciamento:

1. **Missão Global:** Você fornece um objetivo amplo (ex.: *"Analise a arquitetura deste repositório e encontre falhas de segurança no fluxo de dados"*).
2. **Criação de Enxames (*Swarms*):** O Ruflo divide a missão e instancia sub-agentes especializados em paralelo (ex.: um mapeia portas/rotas, outro revisa lógica de API e outro valida vetores de exploração).
3. **Resolução Autônoma:** Com apoio de memória vetorial, se um sub-agente falha em um teste ou encontra um erro, ele registra o ocorrido e recalcula a rota sozinho sem interromper o fluxo.
4. **Consolidação em Markdown:** Ao concluir, consolida vulnerabilidades e patches sugeridos diretamente em arquivos `.md`, alimentando os dashboards do Obsidian.

---

## 7. Checklist de Segurança Pré-Deploy (Go-Live)

Antes de publicar qualquer aplicação em produção, valide obrigatoriamente:

* [ ] **1. Ocultar API Keys:** Garantir que nenhuma chave privada esteja exposta no client-side ou hardcoded.
* [ ] **2. Limpar Secrets do Git:** Verificar histórico de commits e `.gitignore` para remover credenciais vazadas.
* [ ] **3. Public Key do Banco:** Expor apenas chaves públicas anônimas (`anon key`) no front-end.
* [ ] **4. Ativar RLS (Row Level Security):** Habilitar e testar políticas de acesso linha a linha no banco de dados.
* [ ] **5. Criptografia de Dados:** Garantir criptografia em trânsito (HTTPS/TLS) e em repouso para dados sensíveis.
* [ ] **6. Autenticação Server-Side:** Validar sessões e permissões sempre no servidor, nunca apenas no front-end.
* [ ] **7. Restringir Acessos (RBAC/ACL):** Aplicar princípio do menor privilégio nas rotas e endpoints.
* [ ] **8. Bloquear Mass Assignment:** Filtrar explicitamente os campos aceitos no payload das requisições.
* [ ] **9. Adicionar Security Headers:** Configurar CSP, HSTS, X-Frame-Options e X-Content-Type-Options.
* [ ] **10. Proteger Cookies:** Definir flags `HttpOnly`, `Secure` e `SameSite` nos cookies de sessão.
* [ ] **11. Hash nas Senhas:** Armazenar senhas exclusivamente com algoritmos fortes (Argon2 ou bcrypt).

---

## 8. Template de Prompt Estruturado (Projeto Web)

Modelo de prompt para enviar ao **Claude Code** exigindo planejamento prévio, execução modular e controle de contexto:

> **Prompt — Sistema Web de Cadastro de Alunos (Secretaria):**
>
> Atue como um Arquiteto de Software Full-Stack Sênior. Preciso desenvolver uma aplicação web completa (Front-end e Back-end) para uma secretaria escolar realizar o cadastro e gerenciamento de alunos. A interface visual deve ser construída com HTML, CSS e JavaScript.
>
> **Regras Obrigatórias de Execução:**
> 1. **Pense antes de agir:** Antes de escrever qualquer linha de código, apresente um resumo estruturado de tudo o que você entendeu sobre os requisitos, regras de negócio, modelagem de dados e arquitetura de pastas para garantir alinhamento total.
> 2. **Desenvolvimento em Etapas (Repartições):** Divida o projeto em fases incrementais (ex.: Fase 1: Arquitetura e Banco de Dados; Fase 2: API Back-end e Validações; Fase 3: Interface Front-end HTML/CSS; Fase 4: Integração JS e Tratamento de Erros; Fase 5: Segurança e Ajustes Finos).
> 3. **Aprovação por Etapa:** Entregue uma fase por vez e aguarde minha confirmação antes de avançar para a próxima, evitando perder o foco ou gerar código incompleto.
