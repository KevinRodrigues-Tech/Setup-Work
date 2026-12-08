# 🔐 Gerenciamento de Senhas Local & Open Source: KeePassDX & KeePassXC

> **Visão geral:** Documentação completa sobre o ecossistema **KeePass** para gerenciamento de credenciais 100% offline, auditável e multiplataforma — utilizando **KeePassDX** no Android, **KeePassXC** no Linux e Windows, e **KeePassium** no iOS, todos compartilhando o mesmo padrão aberto de cofre criptografado (`.kdbx`).

---

## 📖 O que é o KeePassDX?

O **KeePassDX** é um gerenciador de senhas leve, gratuito e de código aberto (*open source*, licença GPL-3.0) desenvolvido nativamente para **Android**. Ele permite criar, editar e consultar bancos de dados criptografados no formato aberto **KDBX** (`.kdbx`), sem depender de servidores externos, assinaturas ou contas online.

Por utilizar o formato padrão `.kdbx`, o mesmo arquivo de cofre funciona de maneira totalmente interoperável entre computadores e smartphones por meio de clientes *open source* equivalentes:

| Plataforma | Cliente Recomendado | Licença | Papel no Setup |
| :--- | :--- | :--- | :--- |
| **Android** | **KeePassDX** | GPL-3.0 | Cliente móvel principal (biometria, TOTP, Passkeys e Autofill) |
| **Linux** | **KeePassXC** | GPL-2.0 / GPL-3.0 | Cliente desktop principal (extensão de navegador, Agente SSH e Secret Service) |
| **Windows** | **KeePassXC** | GPL-2.0 / GPL-3.0 | Cliente desktop principal (extensão de navegador e integração com sistema) |
| **iPhone (iOS)** | **KeePassium** | GPL-3.0 | Cliente iOS compatível com `.kdbx` e preenchimento automático nativo |

### Principais recursos e arquitetura de segurança

* **Criptografia robusta (KDBX 4):** Suporte às cifras **AES-256**, **ChaCha20** e **Twofish**, protegidas pela função de derivação de chave **Argon2id** (resistente a ataques de força bruta via GPU/ASIC e ataques de canal lateral).
* **Proteção multifator do arquivo:** Permite combinar a **Senha Mestra** com um **Arquivo-Chave (*Key File*)** local ou **Chaves de Hardware** (YubiKey / desafio-resposta HMAC-SHA1).
* **Cofre unificado:** Armazena senhas, códigos de autenticação em dois fatores (**2FA / TOTP**), **Passkeys (WebAuthn)**, chaves SSH, notas seguras e anexos binários.
* **Soberania total dos dados:** O cofre consiste em um único arquivo portátil (`.kdbx`) sob controle exclusivo do usuário, podendo ser sincronizado ponto a ponto (ex.: via Syncthing) ou mantido 100% offline.

---

## 📦 Como Instalar

### 1. Android — KeePassDX

* **Via F-Droid (Recomendado — compilação 100% livre sem rastreadores proprietários):**
  1. Instale o cliente oficial do [F-Droid](https://f-droid.org/).
  2. Pesquise por **KeePassDX** (`com.kunzisoft.keepass.libre`) e toque em **Instalar**.
* **Via Google Play Store:**
  1. Abra a Google Play Store, pesquise por **KeePassDX** (desenvolvido por *Kunzisoft*) e toque em **Instalar**.
* **Via APK direto (GitHub Releases):**
  1. Baixe o pacote `.apk` mais recente na página de [Releases do repositório oficial](https://github.com/Kunzisoft/KeePassDX/releases) e autorize a instalação no Android.

---

### 2. Linux — KeePassXC

Escolha o método correspondente à sua distribuição:

* **Arch Linux / Manjaro:**
  ```bash
  sudo pacman -S keepassxc
  ```

* **Debian / Ubuntu / Linux Mint:**
  ```bash
  sudo apt update && sudo apt install keepassxc
  ```
  *(Opcional — PPA oficial para versões mais recentes no Ubuntu):*
  ```bash
  sudo add-apt-repository ppa:phoerious/keepassxc
  sudo apt update && sudo apt install keepassxc
  ```

* **Fedora:**
  ```bash
  sudo dnf install keepassxc
  ```

* **Flatpak (Universal — recomendado para atualizações automáticas isoladas):**
  ```bash
  flatpak install flathub org.keepassxc.KeePassXC
  ```

* **AppImage (Executável portátil sem instalação):**
  ```bash
  # Baixe o arquivo .AppImage em [https://keepassxc.org/download/](https://keepassxc.org/download/)
  chmod +x KeePassXC-*.AppImage
  ./KeePassXC-*.AppImage
  ```

---

### 3. Windows — KeePassXC

* **Via Winget (Terminal / PowerShell):**
  ```powershell
  winget install -e --id KeePassXCTeam.KeePassXC
  ```

* **Via Chocolatey:**
  ```powershell
  choco install keepassxc
  ```

* **Via Instalador Gráfico (`.msi`) ou Versão Portátil (`.zip`):**
  1. Acesse [keepassxc.org/download](https://keepassxc.org/download/).
  2. Baixe o **Installer (x64)** para instalação padrão no sistema ou o **Portable ZIP** para executar a partir de qualquer diretório sem alterar o registro do Windows.

---

### 4. iPhone (iOS) — KeePassium

Como o KeePassDX é nativo apenas para Android, utilize o **KeePassium** no iOS, que é *open source* e totalmente compatível com o mesmo arquivo `.kdbx`:

1. Abra a **App Store** no iPhone.
2. Pesquise por **KeePassium** e instale a versão gratuita.
3. Abra o aplicativo, toque em **Abrir banco de dados** e aponte para o seu arquivo `.kdbx` (salvo no app *Arquivos* ou em uma pasta sincronizada).

---

## 🔌 Integrações com Navegadores e Sistema

### 1. Navegadores no Desktop (Linux & Windows)

A extensão **KeePassXC-Browser** comunica-se localmente com o aplicativo desktop via *Native Messaging* (sem tráfego de rede) para preencher usuários, senhas, códigos TOTP e Passkeys automaticamente.

#### Passo 1: Instalar a extensão no navegador
Instale a extensão oficial **KeePassXC-Browser**:
* **Firefox / Zen Browser / LibreWolf:** [Firefox Add-ons](https://addons.mozilla.org/firefox/addon/keepassxc-browser/)
* **Brave / Chromium / Google Chrome / Vivaldi / Edge:** [Chrome Web Store](https://chromewebstore.google.com/detail/keepassxc-browser/oboonakemofpalcgghocfoadofidjkkk)

#### Passo 2: Ativar a integração no KeePassXC
1. Abra o **KeePassXC** e destrave seu banco de dados.
2. Acesse **Ferramentas → Configurações → Integração com o navegador**.
3. Marque **Ativar integração com o navegador**.
4. Na aba **Geral**, selecione os navegadores instalados (Firefox, Chromium, Brave, Chrome, Vivaldi, etc.) e clique em **OK**.
   * *Nota para navegadores derivados (como Zen Browser ou Floorp) ou instalações Flatpak:* Caso o navegador não apareça na lista automática, abra a aba **Avançado** na mesma janela e informe manualmente o caminho da pasta `NativeMessagingHosts` do perfil do navegador.

#### Passo 3: Parear a extensão com o cofre
1. Clique no ícone do **KeePassXC-Browser** na barra de extensões do navegador e selecione **Conectar** (*Connect*).
2. Na janela de confirmação exibida pelo KeePassXC, defina um nome identificador para a chave de pareamento (ex.: `Navegador-Principal`) e clique em **Salvar e permitir acesso**.
3. Nos formulários de login, clique no ícone verde do KeePassXC dentro do campo (ou pressione `Ctrl + Shift + U`) para preencher os dados.

---

### 2. Preenchimento Automático e Navegadores no Android (KeePassDX)

#### Passo 1: Ativar o KeePassDX como provedor de preenchimento do Android
1. No **KeePassDX**, abra o menu lateral (`☰`) e acesse **Configurações → Preenchimento de formulários**.
2. Toque em **Definir serviço de preenchimento automático padrão**.
3. Nas configurações do Android, selecione **KeePassDX** e confirme.
4. De volta ao KeePassDX, confirme que **Sugestões integradas** (*Inline suggestions*) e **Seleção manual** estão ativadas.

#### Passo 2: Liberar navegadores baseados em Chromium (Chrome, Brave, Edge)
Navegadores Chromium no Android bloqueiam gerenciadores de senha externos até que a configuração interna seja alterada:
1. Abra o **Chrome** ou **Brave** no Android.
2. Toque em **Menu (`⋮`) → Configurações → Serviços de preenchimento automático**.
3. Marque a opção **Preencher usando outro serviço** e reinicie o navegador.

#### Passo 3: MagiKeyboard (Alternativa para aplicativos bancários)
Para aplicativos que bloqueiam o *Autofill* padrão do Android:
1. No KeePassDX, vá em **Configurações → Preenchimento de formulários → Configurações de teclado do dispositivo** e habilite o **MagiKeyboard**.
2. Ao tocar em um campo de senha, alterne o teclado pelo ícone no canto inferior da tela do Android para o **MagiKeyboard** e insira usuário, senha ou código TOTP com um toque, sem passar pela área de transferência.

---

### 3. Preenchimento Automático no iPhone (KeePassium)

1. No iOS, abra **Ajustes → Geral → Preenchimento Automático e Senhas**.
2. Ative **Preenchimento Automático** e marque **KeePassium** como provedor ativo.
3. Ao tocar em campos de login no Safari, Chrome ou aplicativos, toque em **Senhas** acima do teclado para autenticar via Face ID / Touch ID e preencher as credenciais.

---

### 4. Integrações Avançadas no Desktop (Opcional)

* **Agente SSH Nativo (Linux & Windows):**
  1. Acesse **Ferramentas → Configurações → Agente SSH** e marque **Ativar integração com o Agente SSH**.
  2. Em uma entrada do cofre, anexe sua chave privada (`id_ed25519` ou `id_rsa`) na aba **Avançado** e marque **Adicionar chave ao agente quando o banco de dados for aberto** na aba **Agente SSH**.
  3. Ao destravar o cofre, suas chaves são carregadas na sessão (`ssh-add -l`) e removidas automaticamente quando o cofre é bloqueado.

* **Freedesktop.org Secret Service (Linux):**
  * Em **Ferramentas → Configurações → Secret Service**, o KeePassXC substitui o *GNOME Keyring* ou *KWallet*, armazenando tokens de CLI (Git, Docker, clientes de e-mail) diretamente dentro do arquivo `.kdbx`.
