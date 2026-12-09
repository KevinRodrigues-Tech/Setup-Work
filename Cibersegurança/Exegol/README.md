# Exegol — Ambiente de Segurança Ofensiva em Containers

O **Exegol** é um ecossistema modular de segurança ofensiva baseado em **containers Docker**, projetado para substituir ou complementar distribuições tradicionais (como o Kali Linux) com foco em agilidade, isolamento e reprodutibilidade.

### Por que utilizar o Exegol no Arch Linux?
* **Execução Nativa sem Sobrecarga:** No Linux, os containers compartilham diretamente o kernel do sistema hospedeiro sem precisar de máquinas virtuais intermediárias (como o WSL2 no Windows), garantindo boot instantâneo e consumo mínimo de RAM.
* **Imagens Imutáveis e Testadas:** As ferramentas passam por testes automatizados antes da publicação da imagem, evitando que atualizações quebrem dependências de Python, Ruby ou bibliotecas de rede.
* **Ambientes Descartáveis por Contexto:** Permite manter containers isolados para cada finalidade (laboratórios com VPN, auditoria web, OSINT, DFIR) sem duplicar espaço em disco, pois todos compartilham a mesma imagem base.
* **Persistência Organizada:** Tudo o que é salvo em `/workspace` dentro de um container fica sincronizado automaticamente em `~/.exegol/workspaces/<nome-do-container>` no sistema hospedeiro.

---

## 1. Instalação no Arch Linux

No Arch Linux, o Python bloqueia instalações globais via `pip` (PEP 668). Por isso, a instalação oficial utiliza o `pipx` aliado ao daemon nativo do Docker.

### 1.1. Instalar Docker, `pipx` e suporte gráfico
Instale o motor de containers, o gerenciador de pacotes Python isolados e os utilitários necessários para abrir ferramentas gráficas (Burp Suite, Wireshark, BloodHound) diretamente na sessão X11 ou Wayland/XWayland:

```bash
sudo pacman -Syu docker python-pipx xorg-xhost xorg-xwayland
```

### 1.2. Ativar o serviço Docker e configurar permissões
Habilite o serviço do Docker e adicione seu usuário ao grupo `docker` para gerenciar containers sem `sudo`:

```bash
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
```

> **Nota importante (Arch Linux):** Caso o `pacman -Syu` tenha atualizado o kernel do sistema, **reinicie o computador (`reboot`)** antes de prosseguir. O Docker não consegue carregar os módulos de rede e overlay enquanto o kernel antigo estiver em memória. Além disso, **nunca** crie um `alias` executando o `exegol` com `sudo`, pois isso grava os workspaces com permissão de `root` e bloqueia o redirecionamento de janelas gráficas.

### 1.3. Instalar a CLI do Exegol via `pipx`
Instale o wrapper oficial do Exegol e garanta que `~/.local/bin` esteja no seu `$PATH`:

```bash
pipx install exegol
pipx ensurepath
source ~/.zshrc   # ou source ~/.bashrc
```

Valide a instalação:

```bash
exegol version
```

---

## 2. Download da Imagem Base (`free`)

O Exegol oferece a edição **Community (gratuita)** através da imagem `free`, que já inclui as principais suítes de pentest, Active Directory, web, OSINT e forense pré-configuradas:

```bash
exegol install free
```

Durante o prompt interativo de instalação:
1. `I confirm that I've read and accepted the EULA [y/N]:` → digite **`y`**
2. `Do you want to activate your Exegol subscription now? [y/N]:` → digite **`N`**

Confirme se a imagem foi registrada corretamente:

```bash
exegol info
```

---

## 3. Configuração de Suporte Gráfico (X11 / Wayland)

Por padrão, o servidor gráfico do Arch Linux bloqueia janelas abertas pelo usuário `root` de dentro do container. Libere o acesso apenas para processos locais autorizados:

```bash
xhost +SI:localuser:root
```

Para tornar essa liberação persistente a cada login, adicione a verificação ao seu `~/.zshrc` (ou adicione `exec-once = xhost +SI:localuser:root` na configuração do seu compositor Wayland, como Hyprland ou Sway):

```bash
echo '[ -n "$DISPLAY" ] && xhost +SI:localuser:root >/dev/null 2>&1' >> ~/.zshrc
```

---

## 4. Criação dos Containers Segregados (Sem VPN vs. Com VPN)

Para evitar conflitos de rota e manter o tráfego de laboratórios isolado da internet principal do host, o ambiente é dividido em **dois containers distintos** sobre a mesma imagem `free`:

| Container | Rede | Finalidade Principal |
| :--- | :--- | :--- |
| **`geral`** | Direta do Host (`--net=host`) | OSINT, auditoria web, análise forense/DFIR offline e ataques contra VMs locais (QEMU/KVM). |
| **`labs`** | Túnel Isolado (`--vpn` / `tun0`) | Plataformas de treino (Hack The Box, TryHackMe) e laboratórios privados via OpenVPN. |

### 4.1. Criar o container `geral` (Sem VPN)
Inicie o container com conexão direta à rede do Arch Linux e saia (`exit`) após a criação inicial:

```bash
exegol start geral free
```

### 4.2. Criar o container `labs` (Com VPN isolada)
A flag `--vpn` deve ser informada **no momento da criação** para que o Exegol injete a interface `/dev/net/tun` exclusivamente dentro desse container:

```bash
exegol start labs free --vpn ~/caminho/para/sua-vpn.ovpn
```

*(Caso o arquivo `.ovpn` exija usuário e senha, salve as credenciais em duas linhas em `~/.exegol/vpn-creds.txt` com `chmod 600` e adicione `--vpn-auth ~/.exegol/vpn-creds.txt` ao comando).*

Dentro do container `labs`, aguarde alguns segundos e valide a interface da VPN:

```bash
ip a show tun0
```

---

## 5. Comandos Essenciais de Ciclo de Vida

Após a primeira criação, o Exegol salva a imagem e as configurações de rede de cada container. No dia a dia, utilize apenas os comandos curtos:

```bash
# Listar imagens e status dos containers
exegol info

# Iniciar e entrar no container sem VPN
exegol start geral

# Iniciar e entrar no container com VPN
exegol start labs

# Reiniciar um container (útil após alterar variáveis de ambiente no zshrc)
exegol restart geral

# Parar um container em execução (mantém todos os arquivos de /workspace)
exegol stop labs

# Remover um container (apaga o container, mas preserva ~/.exegol/workspaces/<nome>)
exegol remove labs
```
