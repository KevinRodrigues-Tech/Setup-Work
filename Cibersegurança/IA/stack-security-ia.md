# 🧠 Stack Especializada de IA — Cibersegurança, Dev & Produtividade

> Matriz operacional (`#cyber` • `00-Predefinições Geral`) para seleção estratégica de modelos e ferramentas de Inteligência Artificial por etapa de trabalho — substituindo o uso genérico de uma única IA por uma stack especializada de alto rendimento.

* **Categoria:** Cybersecurity / Inteligência Artificial / Predefinições & Workflow
* **Foco:** Engenharia de Software, Segurança Ofensiva/Defensiva, Gestão de Conhecimento, Mídia e Automação
* **Arquivo de referência:** `seguranca/stack-ia-ciberseguranca.md`

---

## 🗺️ Roteamento de Tarefas por Especialidade

```mermaid
flowchart LR
    Task["🎯 Demanda / Tarefa"] --> Cat{"Qual o Domínio?"}

    Cat -->|"Código & Arquitetura"| Dev["💻 Dev Stack\nClaude Sonnet + Claude Code\nCursor / Copilot + Perplexity"]
    Cat -->|"Pentest, Logs & CVEs"| Sec["🛡️ Cyber Stack\nClaude Code + Perplexity\nGemini Pro (Logs) + DeepSeek"]
    Cat -->|"Estudos & Pesquisa"| Study["📚 Knowledge Stack\nGemini + Perplexity / Consensus\nNotebookLM (Vault / PDFs)"]
    Cat -->|"Design, Vídeo & Áudio"| Media["🎨 Media Stack\nMidjourney / FLUX.1 / DALL·E\nRunway / Luma / Sora + ElevenLabs"]
    Cat -->|"Reuniões & Fluxos"| Auto["⚙️ Ops Stack\nOtter.ai / Fireflies.ai\nMake / Zapier (APIs)"]
```

---

## 📊 Matriz Rápida de Decisão

| Domínio | Etapa / Necessidade | Ferramenta / Modelo Principal | Alternativa / Apoio |
| :--- | :--- | :--- | :--- |
| **Desenvolvimento** | Arquitetura e Estruturação | Claude 3.5 / 3.7 Sonnet | — |
| **Desenvolvimento** | Execução e Edição no Repositório | Claude Code (CLI) | Cursor / GitHub Copilot |
| **Desenvolvimento** | Pesquisa de Docs e APIs | Perplexity AI | — |
| **Desenvolvimento** | Prompts, SQL, Regex e Scripts Rápidos | ChatGPT (GPT-4o) | — |
| **Cibersegurança** | Engenharia Reversa e Análise de Código | Claude 3.5 Sonnet / Claude Code | — |
| **Cibersegurança** | Pesquisa de CVEs, PoCs e Ameaças | Perplexity AI | — |
| **Cibersegurança** | Logs Massivos, PCAPs e Docs Extensos | Gemini Pro | — |
| **Cibersegurança** | Automação de Shell, Bash e Scans Python | DeepSeek-Coder | ChatGPT |
| **Estudos & Pesquisa** | Tutor Didático e Planos de Estudo | Gemini | — |
| **Estudos & Pesquisa** | Pesquisa Factual e Artigos Acadêmicos | Perplexity AI | Consensus |
| **Estudos & Pesquisa** | Base de Conhecimento Pessoal (RAG Local) | NotebookLM | — |
| **Mídia & Design** | Imagens, Fotorrealismo e Diagramas | Midjourney / FLUX.1 | DALL·E 3 |
| **Mídia & Design** | Vídeos e Animações Generativas | Runway Gen-3 Alpha | Luma Dream Machine / Sora |
| **Mídia & Design** | Voz, Narração e Trilhas Sonoras | ElevenLabs | Suno / Udio |
| **Produtividade** | Transcrições e Atas de Reunião | Otter.ai | Fireflies.ai |
| **Produtividade** | Automação Inter-Sistemas via API | Make | Zapier |

---

## 1️⃣ Stack para Desenvolvimento e Engenharia de Software

* **Arquitetura e Estruturação — Claude 3.5 / 3.7 Sonnet:**
  * Modelo principal para raciocínio lógico profundo, modularização de código, design de APIs e manutenção rigorosa do escopo do projeto.
* **Execução e Modificação da Base de Código — Claude Code + Cursor / GitHub Copilot:**
  * **Claude Code:** Agente via terminal/CLI que lê o repositório local, cria arquivos, executa testes e realiza alterações diretas na estrutura do projeto.
  * **Cursor / GitHub Copilot:** Apoio contínuo na IDE para autocompletar contextual e refatorações rápidas linha a linha.
* **Pesquisa de Documentação e APIs — Perplexity AI:**
  * Essencial para consultar sintaxes atualizadas, *breaking changes* de frameworks e documentações oficiais em tempo real.
* **Geração de Prompts e Scripts Rápidos — ChatGPT (GPT-4o):**
  * Ideal para gerar rotinas curtas, consultas em SQL, expressões regulares (Regex), conversão de formatos de dados e prototipagem rápida de prompts.

---

## 2️⃣ Stack para Segurança Cibernética, Redes e Análise Técnica

* **Engenharia Reversa e Análise de Código — Claude 3.5 Sonnet / Claude Code:**
  * Referência para auditoria de código-fonte vulnerável, desmembramento de payloads ofuscados, criação de regras **YARA / Sigma** e entendimento detalhado de rotinas de exploração.
* **Pesquisa de CVEs, PoCs e Ameaças Recentes — Perplexity AI:**
  * Conecta diretamente à web para localizar relatórios de vulnerabilidades recém-publicados, *security advisories* e provas de conceito (PoCs) em repositórios públicos.
* **Processamento de Logs e Documentos Extensos — Gemini Pro:**
  * A janela de contexto de milhões de tokens permite carregar arquivos extensos de logs de rede/firewall, capturas **PCAP** convertidas em texto ou políticas inteiras de conformidade (ISO 27001 / LGPD) de uma só vez.
* **Automação de Shell e Terminal — DeepSeek-Coder / ChatGPT:**
  * Focados na geração ágil de *one-liners* complexos em Bash/Zsh e scripts utilitários em Python para enumeração, parsing de resultados e simulação de tráfego.

---

## 3️⃣ Stack para Estudos, Aprendizado e Gestão de Conhecimento

* **Tutor Didático e Resolução de Dúvidas — Gemini:**
  * Utilizado para quebrar conceitos complexos de redes, sistemas operacionais e programação em etapas didáticas, gerar analogias claras e estruturar planos de estudo interativos.
* **Pesquisa Factual e Validação — Perplexity AI / Consensus:**
  * Pesquisa orientada a fontes verificadas e artigos científicos/acadêmicos com citação direta dos links de origem.
* **Base de Conhecimento Pessoal ("Segundo Cérebro") — NotebookLM:**
  * Ambiente isolado onde você carrega suas próprias notas, PDFs técnicos e documentações; a IA responde estritamente com base no seu material, gera resumos estruturados e cria áudios em formato de debate/podcast para revisão.

---

## 4️⃣ Stack para Criação de Mídia e Design

* **Geração de Imagens e UI/UX:**
  * **Midjourney:** Qualidade estética superior e fotorrealismo.
  * **FLUX.1:** Renderização precisa de textos nítidos dentro de imagens, mockups e diagramas.
  * **DALL·E 3:** Ajustes conversacionais rápidos e iterações visuais via ChatGPT.
* **Geração de Vídeos e Animações:**
  * **Runway Gen-3 Alpha**, **Luma Dream Machine** ou **Sora:** Criação de clipes, transições e efeitos visuais a partir de prompts de texto ou imagens estáticas.
* **Áudio e Voz:**
  * **ElevenLabs:** Referência de mercado para clonagem de voz e narração natural.
  * **Suno / Udio:** Geração de vinhetas, efeitos sonoros e trilhas instrumentais sob medida.

---

## 5️⃣ Stack para Produtividade e Automação de Tarefas

* **Transcrições e Minutas — Otter.ai / Fireflies.ai:**
  * Acompanham reuniões online, gravam, transcrevem e extraem automaticamente resumos e listas de tarefas (*action items*).
* **Automação Inter-Sistemas — Make / Zapier:**
  * Integração via APIs e webhooks para conectar alertas de monitoramento ou e-mails recebidos a ações automatizadas no Notion, Slack ou bancos de dados.
