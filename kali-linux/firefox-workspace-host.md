# 🖥️ Firefox Workspace Setup: Daily Driver & SecOps (Host Machine)

> Arquitetura de navegação diária para a estação principal (**Arch Linux** / **Windows**), equilibrando privacidade, produtividade, integração com Obsidian e investigação OSINT passiva — sem quebrar internet banking, plataformas acadêmicas ou videoconferências.

* **Categoria:** Cybersecurity / Privacidade & SecOps / Daily Driver
* **Ambiente alvo:** Host Machine (Arch Linux + Wayland/Hyprland & Windows)
* **Objetivo:** Isolar sessões por contexto usando Containers, bloquear rastreamento invisível e analisar links/arquivos suspeitos sem expor a identidade principal
* **Arquivo de referência:** `seguranca/firefox-workspace-host.md`

---

## 🏗️ 1. Arquitetura de Isolamento (Containers)

Diferente da VM de Pentest (onde múltiplos perfis via `ProfileManager` oferecem isolamento total), o uso de vários perfis no dia a dia torna a rotina engessada. Na máquina principal, a melhor abordagem é utilizar **Containers** dentro da mesma janela do navegador, isolando completamente cookies, `localStorage` e sessões por aba.

```mermaid
flowchart LR
    Firefox["🦊 Firefox Host (Janela Única)\nHTTPS-Only + DoH (1.1.1.1 / NextDNS)"]

    subgraph Persistentes["Firefox Multi-Account Containers (Sessões Fixas)"]
        C1["🔵 Pessoal / Bancos\nContas financeiras & E-mails"]
        C2["🟢 Estudos & Projetos\nGitHub, Notion & Portais Acadêmicos"]
        C3["🔴 SecOps / OSINT\nThreat Intel, GRC & Links Suspeitos"]
        C4["🟡 Redes Sociais\nMeta, Google & Isolamento Cruzado"]
    end

    subgraph Efemeros["Temporary Containers (Descartáveis)"]
        TC["⚪ Novas Abas & Links Externos\nCookies e cache destruídos ao fechar a aba"]
    end

    Firefox --> Persistentes
    Firefox --> Efemeros
    C3 -. "Análise sem exposição direta" .-> OSINT["VirusTotal / URLScan.io / Shodan"]
```

### Extensões Base de Isolamento

1. **Firefox Multi-Account Containers** *(extensão oficial da Mozilla)* — Crie os quatro ambientes abaixo:
   * 🔵 **Pessoal / Bancos:** Isolado exclusivamente para contas financeiras, corretoras e e-mails pessoais.
   * 🟢 **Estudos & Projetos:** Logado no GitHub, Notion e portais acadêmicos (faculdade / curso técnico).
   * 🔴 **SecOps / OSINT:** Dedicado para investigar links suspeitos, ler relatórios de ameaças (*Threat Intelligence*) e acessar ferramentas de GRC sem misturar com sua identidade pessoal.
   * 🟡 **Redes Sociais:** Isolamento estrito para impedir que plataformas como Meta e Google rastreiem sua navegação cruzada em outros sites.
2. **Temporary Containers** — Trabalha em conjunto com a extensão acima:
   * Configure para que toda vez que você abrir uma **Nova Aba** vazia ou clicar em um **link externo desconhecido**, ele abra automaticamente em um container descartável.
   * Ao fechar a aba, todos os dados (cookies, cache e storage) são destruídos automaticamente.

---

## ⚙️ 2. Hardening Moderado (Equilíbrio entre Segurança e Usabilidade)

Diferente da VM de Pentest, **não** desative o `WebGL` nem o `WebRTC` por completo no host principal — isso quebraria videoconferências (Google Meet, Teams, Zoom), editores visuais e aplicações web modernas.

### 1. Configurações Nativas (`about:preferences`)
Acesse **Configurações > Privacidade e Segurança** (`about:preferences#privacy`) e aplique:

* **Proteção Aprimorada contra Rastreamento:** Defina como **Rigoroso (*Strict*)**.
* **Modo Somente HTTPS (*HTTPS-Only Mode*):** Ative para **Todas as Janelas**.
* **DNS over HTTPS (DoH):** Ative a **Proteção Máxima (*Max Protection*)** e selecione **Cloudflare (`1.1.1.1`)** ou **NextDNS** para impedir que o provedor de internet monitore ou manipule seu tráfego DNS.
* **Permissões:** Marque para bloquear automaticamente novas solicitações de **Localização**, **Câmera** e **Microfone**, exigindo aprovação manual site a site.

### 2. Telemetria (`about:config` / `user.js`)
Digite `about:config` na barra de endereços, aceite o aviso e ajuste:

| Chave (`about:config`) | Valor | Finalidade |
| :--- | :---: | :--- |
| `toolkit.telemetry.enabled` | `false` | Desativa a coleta e o envio de dados de telemetria da Mozilla. |
| `browser.ping-centre.telemetry` | `false` | Desativa o envio de pings de métricas de uso e experiência. |

*(Opcional)* Para aplicar automaticamente via `user.js` na pasta do perfil (`about:support`):
```javascript
// Hardening Moderado — Telemetria (Daily Driver)
user_pref("toolkit.telemetry.enabled", false);
user_pref("browser.ping-centre.telemetry", false);
```

### 3. Otimização de Sistema por Plataforma
* **🐧 Arch Linux (Wayland / Hyprland):** Garanta que o Firefox execute nativamente sobre o protocolo Wayland (melhor desempenho gráfico, suporte a gestos e isolamento entre janelas) exportando a variável de ambiente na sessão:
  ```bash
  mkdir -p ~/.config/environment.d
  echo "MOZ_ENABLE_WAYLAND=1" > ~/.config/environment.d/firefox.conf
  ```
  *(Confirme em `about:support` se o campo **Protocolo da janela / Window Protocol** exibe `wayland`).*
* **🪟 Windows:** O Firefox opera nativamente com aceleração de hardware e sandbox de processos ativados por padrão; mantenha apenas o bloqueio de salvamento nativo de senhas desativado nas configurações para delegar tudo ao gerenciador dedicado.

---

## 🛡️ 3. Extensões: Defesa, Privacidade e Senhas

O *"Kit de Sobrevivência"* diário para bloquear rastreadores, limpar URLs e gerenciar credenciais com segurança:

* **uBlock Origin:** *(Obrigatório)* Bloqueia anúncios, rastreadores e domínios maliciosos. No uso diário, a configuração padrão já oferece excelente proteção sem quebrar sites.
* **Bitwarden (ou Proton Pass):** Gerenciador de senhas open-source com criptografia ponta a ponta. **Regra:** nunca salve senhas diretamente no gerenciador nativo do navegador.
* **ClearURLs:** Remove parâmetros de rastreamento invisíveis anexados aos links (como `utm_source`, `fbclid`, `gclid`), mantendo as URLs limpas antes do carregamento.
* **Privacy Badger:** Aprende e bloqueia rastreadores invisíveis de terceiros automaticamente conforme você navega, sem comprometer a funcionalidade das páginas.
* **LocalCDN:** Intercepta requisições para bibliotecas comuns (como Google Fonts, jQuery ou Bootstrap) e as entrega a partir do cache local da extensão, evitando que CDNs rastreiem seu IP entre diferentes sites.

---

## 🔎 4. Extensões: OSINT Passivo e Análise de Malware (Dia a Dia)

Ferramentas para investigar ameaças, links suspeitos e infraestrutura de forma segura **sem interagir diretamente** com o alvo:

* **VT4Browsers (VirusTotal):** Permite clicar com o botão direito em qualquer link, arquivo ou hash e enviá-lo diretamente para análise multi-engine no VirusTotal antes de baixar ou abrir.
* **Wappalyzer:** Identifica instantaneamente o stack tecnológico (frameworks, CMS, servidores web, analytics e CDNs) dos sites acessados na rotina.
* **Shodan:** Exibe portas abertas, serviços expostos, certificados e informações de hospedagem do IP associado ao site visitado.
* **URLScan.io:** Submete uma URL suspeita para que os servidores remotos do URLScan acessem a página, capturem screenshots e analisem requisições de rede e DOM — sem que o seu IP real chegue perto da infraestrutura maliciosa.

---

## ⌨️ 5. Extensões: Produtividade e Integração de Conhecimento

Para capturar referências técnicas de GRC, redes e desenvolvimento e navegar com velocidade de terminal:

* **Vimium:** Permite navegar, clicar em links (`f`), rolar páginas (`j` / `k`) e alternar abas utilizando apenas atalhos de teclado estilo Vim, eliminando a dependência do mouse.
* **Obsidian Web Clipper:** Extrai artigos, documentações de ferramentas e tutoriais diretamente para o cofre local do **Obsidian** em Markdown limpo com tags estruturadas.
* **Notion Web Clipper:** Salva referências de projetos, ideias de gestão e vagas de emprego de forma organizada no workspace do Notion.
* **Dark Reader:** Força tema escuro adaptativo em qualquer site que não possua modo noturno nativo, reduzindo fadiga visual durante estudos e auditorias longas.
* **SponsorBlock:** Pula automaticamente segmentos patrocinados, introduções longas e pedidos de inscrição em vídeos do YouTube, acelerando o consumo de aulas e tutoriais técnicos.

---

## 📊 Comparativo Rápido: Host (Daily Driver) vs. Kali Linux (Pentest)

| Critério | 🖥️ Host Machine (`Daily Driver & SecOps`) | 🐉 Kali Linux (`Pentest & Recon`) |
| :--- | :--- | :--- |
| **Estratégia de Isolamento** | 1 Perfil + **Multi-Account / Temporary Containers** | 3 Perfis separados (`Recon_OSINT`, `Pentest_Web`, `Estudos_Docs`) |
| **WebRTC & WebGL** | **Ativos** (suporte a chamadas de vídeo e apps web) | **Desativados** (prevenção estrita de vazamento de IP/fingerprint) |
| **Proxy de Interceptação** | Desligado (tráfego direto + DoH) | **FoxyProxy** apontando para Burp Suite / OWASP ZAP (`127.0.0.1:8080`) |
| **Análise de Links Suspeitos** | Passiva via **URLScan.io**, **VT4Browsers** e container descartável | Ativa/isolada dentro da VM com **NoScript** e snapshots KVM |
| **Gestão de Senhas** | **Bitwarden / Proton Pass** ativo no container pessoal | Nenhuma senha pessoal armazenada na VM |
