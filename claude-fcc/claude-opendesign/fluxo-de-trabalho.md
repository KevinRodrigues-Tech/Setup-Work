# 🛡️ Fluxo de Trabalho — Cibersegurança, Automação & Engenharia Visual com OpenDesign

Este documento descreve a rotina operacional integrando o **OpenDesign** (conectado ao **`claude-fcc`**) ao ecossistema de **Cibersegurança**, **Gestão de Conhecimento (`second-brain-kit`)**, **Automação (`n8n`)** e **Ambientes Isolados de Execução (`Exegol` e `Kali Linux VM`)**.

---

## 🧭 Visão Geral da Arquitetura Operacional

Cada camada do ambiente possui uma responsabilidade isolada para manter segurança operacional (OpSec), rastreabilidade e velocidade de entrega:

* **Camada de Execução e Laboratório (`Exegol` & `Kali Linux VM`):** Isolamento total para reconhecimento, enumeração, testes de intrusão, análise de vulnerabilidades e validação de PoCs.
* **Camada de Conhecimento e SOPs (`second-brain-kit`):** Base central em Markdown/Obsidian contendo checklists de auditoria, playbooks, notas de inteligência (CTI/OSINT), registros de achados e templates operacionais.
* **Camada de Orquestração (`n8n`):** Automação de pipelines, coleta e normalização de dados, enriquecimento de indicadores, webhooks e gatilhos entre ferramentas.
* **Camada de Engenharia Visual e Entregáveis (`OpenDesign` + `claude-fcc`):** Transformação de dados técnicos e notas brutas em **Design Systems**, **interfaces de ferramentas de segurança**, **diagramas de arquitetura/ataque**, **dashboards de métricas** e **relatórios executivos/técnicos**.

```mermaid
flowchart TB
    subgraph LAB["1. Execução & Laboratório Isolado"]
        EX[Exegol Containers]
        KL[Kali Linux VM]
    end

    subgraph BRAIN["2. Conhecimento & Automação"]
        SBK[(second-brain-kit<br/>Checklists, Notas & Achados)]
        N8N[n8n Workflows<br/>Coleta, Enriquecimento & Webhooks]
    end

    subgraph VISUAL["3. Engenharia Visual & Entrega (Host)"]
        OD[OpenDesign + Claude Code CLI]
        FCC[claude-fcc Proxy + Headroom]
        MCP[MCPs: Filesystem, Mermaid, Shadcn,<br/>Design Token Bridge, A11y, Playwright, PageDrop]
    end

    EX -->|Logs & Evidências| SBK
    KL -->|Scans & PoCs| SBK
    EX & KL -->|Outputs JSON/Logs| N8N
    N8N -->|Notas Estruturadas| SBK
    SBK <-->|Leitura/Escrita via Filesystem MCP| OD
    OD <--> FCC
    OD <--> MCP
    MCP -->|Interfaces, Relatórios & Previews| OUT[Repositórios GitHub / PDF / URL Pública]
```

---

## 🔄 Ciclo Operacional Passo a Passo

### Etapa 1: Execução Técnica e Coleta de Evidências (`Exegol` + `Kali VM`)

Toda atividade ofensiva, validação de vulnerabilidade ou análise de superfície ocorre estritamente fora do ambiente gráfico principal:

1. **Containers Efêmeros (`Exegol`):** Utilizados no Arch Linux para auditorias web, enumeração rápida, scripts customizados e ferramentas de linha de comando com workspaces dedicados por alvo/projeto.
2. **Máquina Virtual (`Kali Linux VM`):** Utilizada quando há necessidade de isolamento completo de kernel/rede, ferramentas gráficas específicas ou simulações em ambientes segregados.
3. **Saída Padronizada:** Os resultados relevantes (evidências, requisições, CVEs, configurações inseguras e passos de reprodução) são exportados para arquivos Markdown ou JSON limpos.

---

### Etapa 2: Estruturação e Automação (`second-brain-kit` + `n8n`)

Antes de acionar o OpenDesign, os dados brutos passam pela camada de organização e automação:

1. **Consolidação no `second-brain-kit`:**
   * Os achados são registrados seguindo os templates de auditoria, checklists de enumeração e notas técnicas do vault.
   * Cada nota mantém metadados claros (severidade, impacto, vetor de ataque, evidência sanitizada e recomendação de correção).
2. **Pipelines no `n8n`:**
   * Fluxos automatizados processam saídas de ferramentas, cruzam informações de inteligência de ameaças (CTI/OSINT), consultam APIs externas e alimentam notas estruturadas no diretório do projeto.
   * Webhooks do `n8n` podem preparar automaticamente a estrutura de pastas de um novo diagnóstico ou relatório antes da etapa visual.

---

### Etapa 3: Síntese Visual, UI e Entregáveis (`OpenDesign` + MCPs)

Com os dados estruturados no `second-brain-kit`, o **OpenDesign** assume a construção de interfaces, sistemas de design e artefatos visuais de alta legibilidade, utilizando o **`headroom`** para comprimir o contexto enviado ao **`claude-fcc`**.

#### Cenário A — Criação de Design Systems e Interfaces de Ferramentas de Segurança
Aplicado no desenvolvimento de plataformas de diagnóstico de vulnerabilidades, portais de clientes, painéis internos de monitoramento ou aplicações web:

1. **Fundação e Tokens:** O agente lê os requisitos no projeto via **`filesystem`** e estrutura a paleta, tipografia e espaçamentos com o **`Design Token Bridge`** (gerando variáveis CSS/Tailwind e validando contraste desde a origem).
2. **Componentização:** Componentes base são montados com **`shadcn/ui`**, blocos estruturais com **`FlyonUI`** e elementos de alto refinamento visual com **`21st.dev Magic`**.
3. **Identidade e Assets:** Ícones, favicons, banners Open Graph e SVGs animados são gerados e otimizados localmente com **`Prompt-to-Asset`**, **`Allyson`** e **`Imagician`**.
4. **Validação Visual e Acessibilidade:** O **`Playwright`** abre a interface em navegador real para verificar responsividade e estados interativos, enquanto o **`A11y (WCAG)`** audita contraste e semântica ARIA.

#### Cenário B — Relatórios de Auditoria, Modelagem de Ameaças e Apresentações
Aplicado na transformação de relatórios técnicos densos em entregáveis claros para desenvolvedores, gestores ou clientes:

1. **Leitura das Notas:** Via **`filesystem`**, o OpenDesign lê o arquivo Markdown de achados do `second-brain-kit`.
2. **Diagramação de Ataque e Arquitetura:** O **`Mermaid diagrams`** (ou **`Excalidraw Architect`**) converte fluxos de exploração, cadeias de ataque e arquiteturas recomendadas em diagramas SVG/PNG limpos.
3. **Visualização de Métricas:** Quando necessário, os MCPs **`AntV Chart`** ou **`MCP Dashboards`** são ativados sob demanda para gerar gráficos de distribuição de severidade (CVSS), superfície de ataque e status de remediação.
4. **Exportação e Compartilhamento:**
   * Documentos e relatórios navegáveis em HTML podem ser publicados instantaneamente para revisão via **`PageDrop`** (com suporte a proteção por senha e TTL).
   * Versões estáticas para envio formal são convertidas via **`PDFSpark`** (HTML/URL → PDF) ou **`Slideshot`** (apresentações executivas).

---

### Etapa 4: Versionamento e Retroalimentação (`GitHub` + `second-brain-kit`)

1. **Controle de Versão:** Todo código de interface, tokens de Design System e templates HTML/CSS são versionados via **`GitHub` MCP** com commits organizados.
2. **Atualização da Base de Conhecimento:** Novos padrões de UI, prompts de remediação validados e checklists aprimorados retornam ao **`second-brain-kit`**, fechando o ciclo para reutilização em auditorias e projetos futuros.

---

## 🎯 Matriz de Ativação de MCPs por Tarefa

Para manter baixa latência e economia de tokens no **`claude-fcc`**, os servidores MCP são alternados conforme o objetivo da sessão no OpenDesign:

| Tipo de Entrega | MCPs Mantidos Ativos | MCPs Ativados Sob Demanda | Skills Engajadas Automaticamente |
| :--- | :--- | :--- | :--- |
| **Design System & Frontend de Ferramentas** | `filesystem`, `github`, `context7`, `shadcn/ui`, `21st.dev Magic`, `Design Token Bridge`, `A11y`, `playwright`, `headroom` | `FlyonUI`, `Prompt-to-Asset`, `Allyson`, `Imagician`, `Design System Extractor` | Skills de arquitetura UI, tokens, acessibilidade e motion design |
| **Relatório Técnico / Executivo de Auditoria** | `filesystem`, `Mermaid diagrams`, `A11y`, `headroom` | `AntV Chart`, `MCP Dashboards`, `PDFSpark`, `PageDrop`, `Slideshot` | Skills de documentação editorial, decks e visualização de dados |
| **Modelagem de Ameaças & Arquitetura** | `filesystem`, `fetch`, `Mermaid diagrams`, `headroom` | `Excalidraw Architect`, `PageDrop` | Skills de diagramação e documentação técnica |
| **Pesquisa & Prototipação Rápida** | `filesystem`, `fetch`, `context7`, `playwright`, `headroom` | `Aesthetics Wiki`, `Pollinations`, `Pagecast` | Skills de prototipação web e exploração visual |

---

## 🔒 Diretrizes de Segurança Operacional (OpSec)

* **Segregação de Ambiente:** Nenhuma ferramenta ofensiva ou binário não confiável é executado dentro do workspace do OpenDesign; o host gráfico consome apenas artefatos estruturados (Markdown, JSON, logs sanitizados) produzidos no `Exegol` ou na `Kali VM`.
* **Escopo Restrito do `filesystem` MCP:** O servidor `filesystem` deve apontar exclusivamente para pastas dedicadas de projetos e exportação (ex.: `~/projetos` e diretório de saída do vault), nunca para a raiz `/` ou pastas contendo chaves SSH, tokens `.env` ou credenciais de clientes.
* **Sanitização Antes da Inferência:** Credenciais reais, tokens de sessão, PII e dados sensíveis coletados durante auditorias devem ser mascarados nas notas do `second-brain-kit` antes de serem processados pelo agente via `claude-fcc`.
