# 🔄 Fluxo de Sincronização P2P & OpSec: KeePassXC + Syncthing + KeePassDX

> **Visão geral:** Este guia documenta o fluxo operacional completo de sincronização ponto a ponto (*peer-to-peer*) do cofre `.kdbx` entre computador (**KeePassXC**) e smartphone Android (**KeePassDX**) utilizando **Syncthing**, além de um protocolo prático de segurança operacional (**OpSec**) voltado para rotinas de **cibersegurança**.

---

## 🏗️ 1. Arquitetura do Fluxo (Zero-Cloud & P2P)

Em vez de hospedar o banco de senhas em servidores de terceiros ou nuvens comerciais, este setup utiliza sincronização direta entre os dispositivos envolvidos:

```text
┌───────────────────────────────────────┐         ┌───────────────────────────────────────┐
│          COMPUTADOR (Desktop)         │         │          SMARTPHONE (Android)         │
│                                       │         │                                       │
│  ┌─────────────┐     ┌─────────────┐  │  TLS    │  ┌─────────────┐     ┌─────────────┐  │
│  │  KeePassXC  │◄───►│  cofre.kdbx │◄─┼─────────┼─►│  cofre.kdbx │◄───►│  KeePassDX  │  │
│  └─────────────┘     └──────▲──────┘  │  P2P    │  └──────▲──────┘     └─────────────┘  │
│                             │         │         │         │                             │
│                      ┌──────┴──────┐  │         │  ┌──────┴──────┐                      │
│                      │  Syncthing  │◄─┼─────────┼─►│  Syncthing  │                      │
│                      │  (Daemon)   │  │ LAN/WAN │  │   (-Fork)   │                      │
│                      └─────────────┘  │         │  └─────────────┘                      │
└───────────────────────────────────────┘         └───────────────────────────────────────┘
```

### Por que essa arquitetura reduz a superfície de ataque?
* **Dupla camada de proteção:** O arquivo `.kdbx` já é criptografado em repouso (**AES-256** + **Argon2id**). O Syncthing adiciona uma segunda camada de transporte criptografado (**TLS 1.3** com autenticação mútua por certificados de dispositivo).
* **Sem exposição de portas externas:** Não há servidor web, painel administrativo ou API exposta na internet. A troca ocorre diretamente via rede local (`TCP LAN`) ou por *relays* criptografados ponta a ponta quando fora de casa.
* **Disponibilidade offline:** Ambos os dispositivos mantêm uma cópia local completa e funcional mesmo sem acesso à internet.

---

## ⚙️ 2. Configuração da Sincronização Passo a Passo

### Passo 1: Isolar a pasta do cofre
Nunca sincronize diretórios genéricos inteiros (como `Documentos` ou `Home`). Crie uma pasta dedicada exclusivamente ao banco de dados:
* **Linux:** `~/CofreKeePass/`
* **Windows:** `C:\Users\<Usuario>\CofreKeePass\`
* **Android:** `/storage/emulated/0/CofreKeePass/`

### Passo 2: Configurar o Syncthing no Computador
1. Instale e ative o serviço em segundo plano:
   * **Linux (systemd):**
```bash
sudo pacman -S syncthing   # ou: sudo apt install syncthing
systemctl --user enable --now syncthing
```
   * **Windows:** Instale via `winget install Syncthing.Syncthing` (ou utilize o **SyncTrayzor** para gerenciamento na bandeja do sistema).
2. Acesse o painel local em `http://127.0.0.1:8384`.
3. Clique em **Adicionar pasta**, aponte para `~/CofreKeePass` e, na aba **Versionamento de arquivos**, ative o **Versionamento simples** (*Simple File Versioning*) para manter histórico automático contra exclusões acidentais.

### Passo 3: Configurar o Syncthing-Fork e o KeePassDX no Android
1. Instale o **Syncthing-Fork** e o **KeePassDX** (preferencialmente via **F-Droid**).
2. No Android, acesse **Configurações → Aplicativos → Syncthing-Fork → Bateria** e defina como **Sem restrições** (impede o sistema de matar a sincronização em segundo plano).
3. Pareie o computador e o celular via QR Code / ID do dispositivo e compartilhe a pasta `CofreKeePass` **sem definir senha de criptografia de pasta no Syncthing** (o `.kdbx` já possui criptografia nativa; adicionar senha no Syncthing embaralha o arquivo e impede o KeePassDX de lê-lo).
4. Abra o **KeePassDX**, toque em **Selecionar arquivo**, navegue pelo seletor padrão do Android até `/storage/emulated/0/CofreKeePass/` e abra o `.kdbx`.

### Passo 4: Ajustar gravação e recarregamento automático
No **KeePassXC** do computador, acesse **Ferramentas → Configurações → Geral** e ative:
* `[x]` **Salvar automaticamente após cada modificação**
* `[x]` **Recarregar automaticamente o banco de dados quando modificado externamente**
* `[x]` **Usar escrita atômica segura** *(evita que o Syncthing leia o arquivo pela metade durante uma gravação)*

---

## 🔀 3. Protocolo de Prevenção e Resolução de Conflitos

Como o `.kdbx` é um arquivo binário único, edições simultâneas nos dois aparelhos antes da sincronização concluir geram um arquivo paralelo no formato `cofre.sync-conflict-AAAAMMDD-HHMMSS-ID.kdbx`.

### Regras para evitar conflitos no dia a dia
1. **Janela de propagação (5 segundos):** Ao criar ou alterar uma senha no celular ou no PC, aguarde alguns segundos com rede ativa antes de editar o cofre no outro dispositivo.
2. **Não deixe o cofre aberto sem uso:** Configure o bloqueio automático por inatividade em ambos os clientes.

### Como resolver se um conflito ocorrer (sem perder dados)
Nunca apague o arquivo `.sync-conflict` diretamente. Mescle os dois bancos pelo próprio KeePassXC:
1. Abra o arquivo principal (`cofre.kdbx`) no **KeePassXC** do computador.
2. No menu superior, clique em **Banco de Dados → Mesclar de banco de dados...** (*Database → Merge from database...*).
3. Selecione o arquivo `cofre.sync-conflict-*.kdbx` e informe a senha mestra.
4. O KeePassXC comparará os carimbos de data/hora de cada entrada e importará automaticamente todas as alterações mais recentes.
5. Pressione `Ctrl + S` para salvar o banco unificado e exclua o arquivo `.sync-conflict-*`.

---

## 🛡️ 4. Rotina Diária & OpSec para Cibersegurança

Trabalhar com auditoria, pentest, OSINT ou infraestrutura exige separar níveis de risco para que o comprometimento de um ambiente de teste nunca exponha credenciais críticas.

### 1. Compartimentalização em Múltiplos Cofres
Em vez de concentrar tudo em um único arquivo, divida suas credenciais por nível de confiança e contexto de exposição:

| Arquivo de Cofre | Escopo de Uso | Política de Exposição |
| :--- | :--- | :--- |
| **`pessoal.kdbx`** | Bancos, e-mails principais, documentos e contas pessoais | Sincronizado via Syncthing entre PC principal e celular; protegido por Senha Mestra + *Key File*. |
| **`trabalho-sec.kdbx`** | Acessos de clientes, painéis de auditoria, servidores de produção e APIs corporativas | Aberto apenas durante o horário de trabalho na estação principal; bloqueado imediatamente ao encerrar atividades. |
| **`labs-osint.kdbx`** | Contas de pesquisa (*sock puppets*), plataformas de CTF/Labs (HTB, THM), ferramentas e tokens descartáveis | Pode ser aberto dentro de VMs ou contêineres isolados sem risco de vazar senhas pessoais ou de clientes. |

### 2. Segundo Fator Offline com Arquivo-Chave (*Key File*)
Para blindar o cofre contra roubo remoto do arquivo `.kdbx` ou ataques de *keylogger* isolados:
1. No KeePassXC, crie um **Arquivo-Chave** (`chave-mestra.keyx`) em **Banco de Dados → Segurança do Banco de Dados → Adicionar proteção adicional → Adicionar arquivo-chave**.
2. **Regra de ouro:** **NUNCA coloque o arquivo `.keyx` dentro da pasta sincronizada pelo Syncthing.**
3. Transfira o arquivo `.keyx` para o armazenamento interno do celular uma única vez via cabo USB (ou QR Code offline) e salve-o em uma pasta separada (ex.: `Documents/Keys/`).
4. Assim, para abrir o cofre, um invasor precisaria comprometer simultaneamente o armazenamento físico do dispositivo, o arquivo `.kdbx` e a sua Senha Mestra memorizada.

### 3. Gestão de Chaves SSH e Segredos de Terminal
Evite manter chaves privadas sem senha (`~/.ssh/id_ed25519`) ou tokens de API em texto claro em arquivos `.env` soltos pelo sistema:
* **Agente SSH integrado:** Armazene suas chaves SSH dentro do KeePassXC e ative **Adicionar chave ao agente quando o banco de dados for aberto**. Suas chaves ficam disponíveis na memória apenas enquanto o cofre está destravado e são removidas automaticamente quando o cofre bloqueia.
* **Geração de credenciais únicas:** Utilize o gerador integrado configurado para **mínimo de 24 caracteres aleatórios** (letras maiúsculas, minúsculas, números e símbolos) ou *passphrases* de 5+ palavras para senhas que precisem ser digitadas manualmente em terminais/TTY.

### 4. Higiene de Memória, Clipboard e Bloqueio
Ajuste os parâmetros de endurecimento (*hardening*) no **KeePassXC** (**Configurações → Segurança**):
* **Limpar área de transferência após:** `10 segundos` (impede que scripts ou aplicativos em segundo plano leiam senhas copiadas).
* **Bloquear banco de dados após inatividade:** `180 segundos` (3 minutos).
* **Bloquear ao bloquear a tela ou suspender o sistema:** Ativado.
* **No Android (KeePassDX):** Ative o desbloqueio por biometria vinculado ao *Android Keystore* (chip de segurança do aparelho) para acesso rápido na rua sem precisar digitar a senha mestra em locais públicos sob risco de *shoulder surfing*.

### 5. Estratégia de Backup 3-2-1 (Sincronização ≠ Backup)
O Syncthing replica alterações instantaneamente — se um arquivo for corrompido ou uma entrada for apagada por engano e salva, a exclusão será propagada para o outro dispositivo:
* **Cópia 1:** PC principal (`~/CofreKeePass/`).
* **Cópia 2:** Smartphone Android (`/storage/emulated/0/CofreKeePass/`).
* **Cópia 3 (Cold Backup):** Cópia periódica manual (mensal ou após grandes alterações) do arquivo `.kdbx` e do `.keyx` em um pendrive criptografado (LUKS/VeraCrypt) guardado fisicamente em local seguro.
