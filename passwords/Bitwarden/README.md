# 🔐 Bitwarden — Gerenciador de Senhas Multiplataforma & Integração com OpenBot

Documentação completa da arquitetura, instalação, migração de cofres e integração automatizada do **Bitwarden** no meu ambiente de trabalho (**Arch Linux**, **Windows**, **Android**, **iPhone/iOS** e **OpenBot**).

---

## 📌 O que é o Bitwarden?

O **Bitwarden** é um gerenciador de senhas **100% open-source** (licenças AGPL-3.0 / GPL-3.0) com criptografia de ponta a ponta (*zero-knowledge*). Todos os dados do cofre (senhas, passkeys, códigos TOTP, notas seguras e chaves) são criptografados localmente no dispositivo antes de serem sincronizados com o servidor, garantindo que apenas o dono da **Senha Mestra** consiga descriptografar as informações.

### Por que migrei do KeePassXC + Syncthing para o Bitwarden?

Anteriormente, meu fluxo utilizava **KeePass / KeePassXC** com um arquivo `.kdbx` sincronizado via **Syncthing**. Apesar de funcional entre Linux e Android, a arquitetura baseada em arquivo apresentou gargalos importantes ao expandir o ecossistema:

| Critério | Fluxo Anterior (KeePassXC + Syncthing) | Fluxo Atual (Bitwarden) |
| :--- | :--- | :--- |
| **Sincronização no iOS** | Limitada pela suspensão em segundo plano do iOS e restrições de versão nos clientes Syncthing (ex.: Synctrain) | Sincronização nativa em segundo plano e AutoFill integrado ao sistema |
| **Conflitos de Arquivo** | Risco de gerar `.sync-conflict` ao editar senhas simultaneamente em dispositivos diferentes | Sincronização granular por item via API criptografada |
| **Automação com Agentes (OpenBot)** | Exigia desbloqueio manual de arquivo local | Integração nativa via `bitwarden-cli` (`bw`) com isolamento por pasta |
| **Custo e Código** | Open-source e gratuito | Open-source e gratuito para dispositivos ilimitados |

---

## 💻 Instalação e Troubleshooting por Plataforma

### 1. Arch Linux (Desktop + CLI)

No Arch Linux, tanto o aplicativo gráfico quanto a CLI (`bw`) são necessários: o primeiro para uso diário e integração com o navegador, e o segundo para alimentar o **OpenBot**.

#### ⚠️ Problema encontrado e solução aplicada
Ao instalar os pacotes diretamente do repositório oficial (`sudo pacman -S bitwarden bitwarden-cli`), os clientes falharam no login com o erro:
> `Please update your app to continue using Bitwarden`

Isso ocorre porque os servidores do Bitwarden exigem uma versão mínima recente do cliente e os pacotes do repositório `extra` do Arch podem levar alguns dias para acompanhar os lançamentos upstream.

**Solução:** Remover os pacotes desatualizados do `pacman` e instalar os binários oficiais atualizados via **AUR**:

```bash
# 1. Remover os pacotes desatualizados do repositório oficial
sudo pacman -Rns bitwarden bitwarden-cli

# 2. Instalar os binários oficiais mais recentes via AUR (yay ou paru)
yay -S bitwarden-bin bitwarden-cli-bin
```

*(Alternativas caso não utilize AUR: `flatpak install flathub com.bitwarden.desktop` para o app gráfico e `sudo npm install -g @bitwarden/cli` para a CLI).*

#### Integração com o Navegador (Linux)
1. Instale a extensão oficial do **Bitwarden** no navegador.
2. No aplicativo desktop, acesse **Configurações → Segurança da conta** e ative **Permitir integração com navegador**.
3. Nas configurações da extensão, ative **Desbloquear com biometria/desktop** para sincronizar o estado de desbloqueio entre o app e o navegador.

---

### 2. Windows

1. **Instalação via WinGet (PowerShell ou CMD):**
   ```powershell
   winget install Bitwarden.Bitwarden
   ```
2. Instale a extensão oficial do **Bitwarden** no navegador principal (Edge, Chrome, Brave ou Firefox).
3. **Configuração de desbloqueio rápido:**
   * No app desktop, abra **Arquivo → Configurações → Segurança da conta**.
   * Ative **Desbloquear com Windows Hello** (PIN ou biometria) e **Permitir integração com navegador**.

---

### 3. Android

1. Instale o aplicativo oficial **Bitwarden** pela Google Play Store e faça login (e-mail + Senha Mestra + 2FA).
2. **Ativar o Preenchimento Automático do sistema:**
   * Acesse **Configurações → Preenchimento automático → Serviços de preenchimento automático**.
   * Ative a chave principal e selecione **Bitwarden** como provedor padrão do Android.
   * Ative também **Usar preenchimento automático integrado** para compatibilidade direta com navegadores baseados em Chromium.
3. **Segurança e Biometria:**
   * Em **Configurações → Segurança da conta**, ative **Desbloquear com biometria** e defina o tempo limite do cofre para **15 minutos** com ação **Bloquear**.

---

### 4. iPhone (iOS)

1. Instale o aplicativo oficial **Bitwarden** pela App Store e autentique sua conta.
2. **Configurar o AutoFill nativo do iOS:**
   * Abra **Ajustes → Geral → Preenchimento Automático e Senhas**.
   * Ative **Preenchimento Automático de Senhas e Chaves-senha**.
   * Marque **Bitwarden** na lista de provedores (após migrar as senhas antigas, desmarque o app **Senhas** da Apple para evitar sugestões duplicadas).
3. **Biometria:**
   * No app Bitwarden, acesse **Configurações → Segurança da conta**, ative **Desbloquear com Face ID** (ou Touch ID) e configure o bloqueio automático para **15 minutos**.

---

## 🔄 Migração de Senhas e Unificação do Cofre

Para centralizar todas as credenciais no Bitwarden sem perda de dados, realizei a migração a partir de duas fontes: **KeePassXC** e **Senhas da Apple (iCloud)**.

### 1. Migração do KeePassXC (Arch Linux)

1. **Exportação em XML (preserva pastas, notas e campos extras):**
   * No **KeePassXC**, acesse **Banco de dados → Exportar → Exportar para XML (KeePass 2.x)...** e salve temporariamente em `~/Downloads/keepass-export.xml`.
2. **Importação no Bitwarden:**
   * Acesse `https://vault.bitwarden.com` → **Ferramentas → Importar dados**.
   * Selecione o formato **KeePass 2 (xml)**, envie o arquivo e confirme.
3. **Limpeza de segurança (remoção do arquivo em texto puro):**
   ```bash
   rm -f ~/Downloads/keepass-export.xml
   ```

---

### 2. Migração das Senhas da Apple / iCloud (iPhone & Windows)

#### ⚠️ Limitação identificada no Windows
Ao ativar **Senhas e Chaves** no aplicativo **iCloud para Windows** e abrir o cliente **Senhas do iCloud**, constatou-se que a versão Windows da Apple oferece apenas a opção **Importar Senhas...**, sem recurso nativo de exportação em lote para `.csv`.

#### Métodos aplicados para concluir a migração:
* **Via iPhone (iOS 18.2+):**
  1. No iPhone, acesse **Ajustes → Apps → Safari → Exportar**.
  2. Deixe apenas **Palavras-passe / Senhas** selecionado e salve o arquivo `.csv` no app **Arquivos**.
  3. Importe o arquivo em `https://vault.bitwarden.com` (**Ferramentas → Importar dados** → formato **Apple Passwords (csv)**).
  4. Exclua imediatamente o `.csv` do app **Arquivos** e da pasta **Apagados**.
* **Transferência direta lado a lado (alternativa sem gerar CSV):**
  * Utilizando o **Senhas do iCloud** aberto lado a lado com o **Bitwarden Desktop** no Windows para transferir registros pontuais diretamente sem expor um arquivo CSV descriptografado no disco.
* **Transição gradual no iOS:**
  * Durante a virada, ambos os provedores (**Senhas** da Apple e **Bitwarden**) foram mantidos ativos no AutoFill do iOS para capturar logins automaticamente antes de desativar o cofre da Apple definitivamente.

---

## 🛡️ Políticas de Segurança (Hardening)

* **Autenticação em Dois Fatores (2FA):** Ativada via aplicativo autenticador (TOTP) em `vault.bitwarden.com → Configurações → Segurança → Login em duas etapas`.
* **Bloqueio vs. Logout:** Todos os clientes foram configurados para **Bloquear** (*Lock*) após 15 minutos de inatividade (exigindo biometria/Windows Hello ou Senha Mestra), mantendo o cofre sincronizado em segundo plano sem exigir novo 2FA a cada uso.
* **Backup Frio:** Senha Mestra registrada offline em local físico seguro (devido à arquitetura *zero-knowledge*, não existe recuperação de conta sem ela).

---

## 🤖 Integração com o OpenBot (Arch Linux)

O **OpenBot** integra-se ao Bitwarden localmente via CLI (`bw`) para preencher credenciais de forma automatizada durante a execução de agentes, mantendo isolamento estrito do restante do cofre.

### Como funciona o controle de acesso e segurança

1. **Isolamento por Pasta (`Shared with OpenBot`):**
   * O OpenBot **não** tem acesso irrestrito ao cofre completo. Ele enxerga exclusivamente os itens movidos para uma pasta com o nome exato **`Shared with OpenBot`**.
2. **Restrições nativas do conector:**
   * Só utiliza credenciais com correspondência exata de origem `HTTPS`.
   * Ignora itens configurados com *Master Password Re-prompt* (solicitação extra de senha mestra) ou regras personalizadas de URI.
3. **Escopo entre agentes:**
   * Todos os agentes locais executados na máquina compartilham o acesso aos logins presentes dentro de `Shared with OpenBot` enquanto a sessão estiver ativa.
4. **Expiração em memória:**
   * A chave de sessão fica armazenada apenas na memória RAM e expira automaticamente após **8 horas sem uso do cofre** ou ao fechar o OpenBot (podendo ser revogada manualmente a qualquer momento via botão **Desconectar**).

### Passo a passo para conectar o OpenBot

1. **Autenticar a CLI no terminal do Arch Linux:**
   ```bash
   bw login
   ```
2. **Criar a pasta de isolamento no Bitwarden:**
   * No app desktop ou extensão, crie a pasta **`Shared with OpenBot`** e mova para ela apenas os logins autorizados para automação.
3. **Sincronizar o cofre local e gerar a chave de sessão:**
   ```bash
   bw sync
   bw unlock --raw
   ```
   *(O comando `bw unlock --raw` solicita a Senha Mestra e imprime apenas o token de sessão em Base64).*
4. **Vincular no OpenBot:**
   * Copie a chave gerada no terminal (nunca a Senha Mestra).
   * No **OpenBot**, abra **Loja → Apps → Bitwarden**, cole o token no campo **Chave de sessão do Bitwarden** e clique em **Conectar Bitwarden**.
