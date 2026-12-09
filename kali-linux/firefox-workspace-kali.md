# 🦊 Firefox Workspace Setup: Kali Linux & Cibersegurança

> Arquitetura de isolamento operacional (OPSEC) para transformar o Firefox do Kali Linux em uma estação de trabalho dividida em três ambientes independentes: **Reconhecimento/OSINT**, **Pentest Web** e **Documentação/Estudos**.

* **Categoria:** Cybersecurity / OPSEC / Hardening & Web Pentest
* **Ambiente alvo:** Kali Linux (VM QEMU/KVM ou Bare-Metal)
* **Objetivo:** Evitar contaminação de cookies, vazamento de IP/fingerprint e ruído de requisições em proxies de interceptação
* **Arquivo de referência:** `seguranca/firefox-workspace-kali.md`

---

## 🏗️ 1. Arquitetura do Workspace (Gestão de Perfis)

Nunca utilize o mesmo perfil para navegar na internet pessoal, realizar OSINT passivo e auditar aplicações web. O isolamento impede que cookies de sessão vazem entre alvos ou contaminem relatórios.

```mermaid
flowchart LR
    Firefox["🦊 Firefox (Kali Linux)\nfirefox -ProfileManager"]

    subgraph P1["Perfil 1: Recon_OSINT"]
        OSINT["Modo Silencioso / Hardened\n• WebRTC & WebGL OFF\n• DoH Máximo (Cloudflare/NextDNS)\n• Proxy Desligado"]
    end

    subgraph P2["Perfil 2: Pentest_Web"]
        Pentest["Modo Ataque / Auditoria\n• FoxyProxy → 127.0.0.1:8080\n• PwnFox Containers (IDOR)\n• Sem ruído de prefetch"]
    end

    subgraph P3["Perfil 3: Estudos_Docs"]
        Docs["Modo Produtividade\n• Contas autenticadas (GitHub/Notion)\n• MarkDownload / Obsidian Clipper\n• Print & Anotações"]
    end

    Firefox --> P1
    Firefox --> P2
    Firefox --> P3

    OSINT -->|"Tráfego Direto / VPN"| Target1((Alvo Passivo))
    Pentest -->|"HTTP/HTTPS + CA Cert"| Proxy["Burp Suite / OWASP ZAP\n(127.0.0.1:8080)"]
    Proxy --> Target2((Aplicação Alvo))
    Docs --> Vault["📓 Obsidian Vault / GitHub"]
```

### Criação e Execução dos Perfis

1. No terminal do Kali Linux, abra o gerenciador de perfis:
```bash
firefox -ProfileManager
```

2. Crie **três perfis distintos**:
   * **`Recon_OSINT`:** Perfil silencioso. Focado em não deixar rastros enquanto investiga alvos. Proxy desligado.
   * **`Pentest_Web`:** Perfil barulhento. Feito para testar e quebrar aplicações. Configurado para enviar todo o tráfego para o **Burp Suite** ou **OWASP ZAP**.
   * **`Estudos_Docs`:** Perfil logado nas suas contas (Notion, GitHub, etc.) para pesquisa, leitura de write-ups e clipagem para o **Obsidian**.

3. **Atalhos de Terminal (Abrir perfis simultaneamente com `--no-remote`):**
```bash
# Adicione ao seu ~/.zshrc ou ~/.bashrc no Kali Linux
alias ff-osint='firefox -P "Recon_OSINT" --no-remote &'
alias ff-pentest='firefox -P "Pentest_Web" --no-remote &'
alias ff-docs='firefox -P "Estudos_Docs" --no-remote &'
```

---

## ⚙️ 2. Hardening de OPSEC (`about:config`)

Aplique estas configurações nos perfis **`Recon_OSINT`** e **`Pentest_Web`** para bloquear vazamentos de rede/hardware do Kali Linux e impedir que requisições automáticas do navegador sujem o histórico do Burp Suite.

Digite `about:config` na barra de endereços, aceite o aviso de risco e configure as chaves abaixo:

### 🛑 Prevenção de Vazamento de IP e Fingerprint

| Chave (`about:config`) | Valor | Efeito / Proteção |
| :--- | :---: | :--- |
| `media.peerconnection.enabled` | `false` | Desativa WebRTC — impede vazamento do seu IP real mesmo usando VPN. |
| `privacy.resistFingerprinting` | `true` | Ativa as proteções anti-fingerprinting herdadas do Tor Browser. |
| `webgl.disabled` | `true` | Desativa WebGL, amplamente utilizado para fingerprinting de placa gráfica/hardware. |
| `geo.enabled` | `false` | Desativa a API de geolocalização do HTML5. |

### 🔇 Redução de Ruído (Evitar Requisições em Background no Burp)

| Chave (`about:config`) | Valor | Efeito / Proteção |
| :--- | :---: | :--- |
| `network.dns.disablePrefetch` | `true` | Impede resolução antecipada de DNS para links da página. |
| `network.prefetch-next` | `false` | Impede o pré-carregamento automático de páginas vinculadas. |
| `network.http.speculative-parallel-connections` | `false` | Impede conexões especulativas ao apenas passar o cursor sobre links. |
| `browser.safebrowsing.downloads.enabled` | `false` | Impede o envio de hashes/metadados de arquivos baixados para o Google Safe Browsing durante testes. |

### 📡 Controle de Telemetria e Headers

| Chave (`about:config`) | Valor | Efeito / Proteção |
| :--- | :---: | :--- |
| `toolkit.telemetry.enabled` | `false` | Desativa o envio de telemetria para a Mozilla. |
| `network.http.sendRefererHeader` | `0` ou `2` | Controla o envio do cabeçalho `Referer`. Use `0` para OSINT severo (nunca envia) ou `2` (padrão) no Pentest para não quebrar fluxos legítimos de login/CSRF. |

### ⚡ Aplicação Automatizada via `user.js` (Opcional)
Para aplicar todas as chaves acima de uma vez sem editar manualmente uma por uma, salve o bloco abaixo como `user.js` dentro da pasta dos perfis `Recon_OSINT` e `Pentest_Web` (localizada via `about:support`) e reinicie o Firefox:

```javascript
// OPSEC: Vazamento de IP e Fingerprinting
user_pref("media.peerconnection.enabled", false);
user_pref("privacy.resistFingerprinting", true);
user_pref("webgl.disabled", true);
user_pref("geo.enabled", false);

// OPSEC: Redução de Ruído no Proxy (Burp/ZAP)
user_pref("network.dns.disablePrefetch", true);
user_pref("network.prefetch-next", false);
user_pref("network.http.speculative-parallel-connections", false);
user_pref("browser.safebrowsing.downloads.enabled", false);

// OPSEC: Telemetria e Referer (altere para 2 no perfil Pentest_Web se necessário)
user_pref("toolkit.telemetry.enabled", false);
user_pref("network.http.sendRefererHeader", 0);
```

---

## 🛡️ 3. Configurações Nativas de Segurança (`about:preferences`)

Acesse **Configurações > Privacidade e Segurança** (`about:preferences#privacy`) e ajuste:

* **Proteção Aprimorada contra Rastreamento:** Altere para **Rigoroso (*Strict*)**.
* **DNS over HTTPS (DoH):** Ative a **Proteção Máxima** e selecione **Cloudflare** ou **NextDNS** (essencial para impedir que seu provedor/rede local enxergue as resoluções de DNS durante investigações OSINT).
* **Modo Somente HTTPS (*HTTPS-Only Mode*):** Selecione **Ativar o modo somente HTTPS em todas as janelas**.

---

## 🧩 4. Extensões por Perfil e Função

### 🛡️ OPSEC & Privacidade (Defesa — `Recon_OSINT` & `Pentest_Web`)
*Foco: Ocultar identidade, limpar parâmetros de rastreamento e bloquear scripts hostis.*

* **uBlock Origin:** Bloqueador de anúncios, rastreadores e domínios maliciosos (habilite listas adicionais de privacidade nas configurações).
* **Cookie AutoDelete:** Destrói cookies e armazenamento local automaticamente ao fechar cada aba.
* **User-Agent Switcher and Manager:** Essencial para OSINT e para contornar filtros simples de WAF simulando acesso via Android, iPhone ou navegadores legados.
* **ClearURLs:** Remove automaticamente parâmetros de rastreamento das URLs (ex.: `?utm_source=...`, `fbclid`).
* **NoScript:** Bloqueia a execução de JavaScript por padrão — indispensável ao abrir domínios suspeitos de phishing ou malware sem executar payloads no navegador.
* **CanvasBlocker:** Injeta ruído aleatório nas APIs de renderização gráfica (`Canvas`) para impedir identificação única da máquina.

---

### 🔍 Reconhecimento & OSINT (Coleta Passiva — `Recon_OSINT`)
*Foco: Extrair o máximo de inteligência sobre a infraestrutura e tecnologias do alvo.*

* **Wappalyzer:** Identifica o stack tecnológico da aplicação (CMS, frameworks front-end/back-end, servidores web e CDNs).
* **Shodan:** Exibe portas abertas, serviços expostos e informações de ASN do IP onde o site está hospedado.
* **Hunter / Snov.io:** Descobre endereços de e-mail corporativos vinculados ao domínio investigado.
* **DotGit:** Alerta imediatamente caso existam repositórios `.git` ou arquivos sensíveis (`.env`, `.bak`, `.DS_Store`) expostos publicamente.
* **BuiltWith:** Alternativa aprofundada ao Wappalyzer que mostra o histórico completo de tecnologias utilizadas pelo domínio ao longo do tempo.
* **Mitaka:** Permite selecionar qualquer IP, domínio, hash ou URL na página e, via menu de contexto (botão direito), consultar diretamente no VirusTotal, Censys, Shodan e OSINT Frameworks.
* **FOFA Pro View:** Integração com o motor de busca FOFA, altamente eficaz para mapear ativos e infraestruturas na Ásia/China.

---

### ⚔️ Pentest Web & Exploração (Ataque — `Pentest_Web`)
*Foco: Interceptação de tráfego, manipulação de sessões, injeção de payloads e detecção de falhas.*

* **FoxyProxy Standard:** *(Obrigatório)* Alterna rapidamente o roteamento de tráfego para o proxy do **Burp Suite** ou **OWASP ZAP** (`127.0.0.1:8080`).
* **PwnFox + Firefox Multi-Account Containers:** Permite abrir abas isoladas por cor/contexto (ex.: *Aba Vermelha = Admin*, *Aba Verde = Usuário Comum*, *Aba Azul = Deslogado*). O PwnFox envia o cabeçalho da cor ao Burp Suite, facilitando testes simultâneos de **IDOR** e quebra de controle de acesso.
* **Hack-Tools:** Canivete suíço em painel rápido com payloads prontos de Reverse Shell, XSS, SQLi, LFI e encoders/decoders.
* **HackBar V2 / HackBar:** Barra auxiliar para manipular parâmetros `GET`/`POST`, headers e testar injeções SQL/LFI rapidamente.
* **Hackvertor:** Realiza encoding e decoding encadeado (Base64, Hex, URL, HTML Entities, JWT) diretamente no navegador.
* **Retire.js:** Analisa bibliotecas JavaScript carregadas na página e alerta sobre versões desatualizadas com CVEs conhecidas.
* **Cookie-Editor:** Interface prática para visualizar, criar, editar ou excluir cookies manualmente (útil em testes de *Session Hijacking* e manipulação de JWT).
* **ModHeader:** Injeta ou altera cabeçalhos HTTP em tempo real (ex.: adicionar `X-Forwarded-For: 127.0.0.1` ou `X-Original-URL` para testar bypass de restrição de IP/ACL).
* **TruffleHog:** Escaneia o código front-end e bundles JavaScript em busca de chaves de API (AWS, GCP, Stripe, GitHub) expostas.

---

### 📝 Produtividade & Integração com Obsidian (`Estudos_Docs`)
*Foco: Capturar evidências, documentar vulnerabilidades e organizar write-ups no Obsidian.*

* **MarkDownload (Markdown Web Clipper):** Converte qualquer artigo, documentação ou write-up web diretamente para sintaxe Markdown limpa, pronta para salvar no vault do Obsidian.
* **Obsidian Web Clipper:** Extensão oficial para recortes rápidos e envio estruturado de notas para o Obsidian.
* **FireShot / Lightshot:** Captura de tela completa ou de área selecionada com ferramentas de destaque, setas e anotações para anexar evidências em relatórios de pentest.
* **Copy as Markdown:** Copia links, abas e imagens já formatados em `[texto](link)` para colar diretamente nas anotações do CEET, faculdade ou documentação de projetos.

---

## 🛠️ 5. Integração com Ferramentas Nativas do Kali

### 1. Importação do Certificado CA do Burp Suite (`Pentest_Web`)
Sem o certificado raiz do Burp instalado, o Firefox bloqueará conexões HTTPS interceptadas:

1. No perfil **`Pentest_Web`**, ative o proxy do Burp Suite no **FoxyProxy** (`127.0.0.1:8080`).
2. Acesse **`http://burp`** na barra de endereços e clique em **CA Certificate** para baixar o arquivo `cacert.der`.
3. Vá em **Configurações (`about:preferences`) > Privacidade e Segurança > Certificados > Ver Certificados...**
4. Na aba **Autoridades**, clique em **Importar...**, selecione o `cacert.der` e marque **Confiar nesta CA para identificar sites**.

### 2. Backup e Portabilidade dos Perfis
Para restaurar todo o ambiente instantaneamente ao recriar uma VM Kali Linux ou container:

1. Acesse **`about:support`** em cada perfil e localize o caminho em **Pasta do perfil** (*Profile Directory*, geralmente em `~/.mozilla/firefox/<id>.<nome-do-perfil>`).
2. Compacte os perfis configurados:
```bash
tar -czvf firefox-kali-profiles-backup.tar.gz ~/.mozilla/firefox/
```

> **⚠️ Atenção de Segurança (OPSEC):** Nunca suba o arquivo `.tar.gz` bruto do perfil `Estudos_Docs` (ou perfis com cookies/histórico ativo) em um repositório **público** do GitHub, pois ele contém tokens de sessão (`cookies.sqlite`) e histórico de navegação. Para repositórios públicos, versione apenas os arquivos `user.js` e a lista de extensões, mantendo o backup completo criptografado (ex.: `gpg -c`) ou em armazenamento privado.
