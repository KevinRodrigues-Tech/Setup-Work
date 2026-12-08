# Integração n8n (Docker) + Exegol + Claude Code (MCP)

Guia completo para conectar workflows do **n8n** (rodando em Docker) aos containers ofensivos do **Exegol** no **Arch Linux**, permitindo executar ferramentas de segurança (`subfinder`, `nuclei`, `nmap`, `httpx`, `ffuf`) de forma isolada e expô-las sob demanda para o **Claude Code (`claude-fcc`)** via **MCP (`n8n-tools`)**.

---

## Arquitetura & Modelo de Segurança

Em vez de montar `/var/run/docker.sock` dentro do container do n8n — o que concederia privilégio equivalente a `root` no Docker do host para qualquer fluxo ou agente conectado — esta arquitetura utiliza uma **ponte SSH restrita** para o host (`host.docker.internal`) combinada com montagem **somente leitura (`:ro`)** dos workspaces do Exegol.

```text
┌─────────────────────────────┐
│   Claude Code (claude-fcc)  │
└──────────────┬──────────────┘
               │ MCP (HTTP + Bearer Token)
               ▼
┌─────────────────────────────┐
│  Container n8n (n8n_app)    │
│  ├─ MCP Server Trigger      │
│  ├─ Call Workflow Tool      │
│  └─ Nó SSH ─────────────────┼──► host.docker.internal:22 (Chave restrita)
└──────────────┬──────────────┘            │
               │ Volume (:ro)              ▼
               │                ┌──────────────────────────┐
               │                │ Host Arch Linux (sshd)   │
               │                │ └─ docker exec exegol-*  │
               │                └──────────┬───────────────┘
               │                           ▼
               │                ┌──────────────────────────┐
               └───────────────►│ Container Exegol         │
                 /workspace     │ (/root/.asdf/shims/...)  │
                                └──────────────────────────┘
```

### Garantias de Isolamento
- **Sem acesso direto ao Docker Daemon:** O container `n8n_app` não possui socket Docker montado.
- **Chave SSH restrita:** A chave `~/.ssh/n8n_exegol` bloqueia *port forwarding*, *X11 forwarding* e *agent forwarding*.
- **Sanitização de entrada:** Parâmetros vindos da IA (`$fromAI`) passam por regex (`replace(/[^a-zA-Z0-9.-]/g, "")`) antes de entrar no shell do container.
- **Workspaces em modo somente leitura:** O n8n lê relatórios gerados no Exegol via `/exegol-workspaces` sem permissão para alterar arquivos do ambiente.

---

## Pré-requisitos

- **n8n + PostgreSQL** configurados em `~/n8n-stack` e conectados ao Claude Code (`n8n-tools`).
- **Exegol** instalado no Arch Linux com pelo menos um container criado (ex.: `exegol-geral`).
- **OpenSSH** instalado no host Arch Linux.

---

## Etapa 1: Configurar SSH Dedicado no Host (Arch Linux)

### 1. Instalar e ativar o daemon SSH (`sshd`)
```bash
sudo pacman -S --needed openssh
sudo systemctl enable --now sshd
systemctl is-active sshd
```

### 2. Gerar um par de chaves exclusivo para o n8n
```bash
ssh-keygen -t ed25519 -f ~/.ssh/n8n_exegol -N "" -C "n8n-exegol"

echo -n "no-port-forwarding,no-X11-forwarding,no-agent-forwarding " >> ~/.ssh/authorized_keys
cat ~/.ssh/n8n_exegol.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### 3. Registrar a assinatura do host e validar a chave
> **Nota:** Na primeira conexão local, use `-o StrictHostKeyChecking=accept-new` para gravar a chave do `localhost` em `~/.ssh/known_hosts`. Usar `-o BatchMode=yes` antes disso retorna `Host key verification failed`.

```bash
ssh -i ~/.ssh/n8n_exegol -o StrictHostKeyChecking=accept-new localhost whoami
# Saída esperada: seu nome de usuário (ex.: rodrigues)
```

---

## Etapa 2: Preparar o Container Exegol

O comando `docker exec` funciona apenas em containers ativos. Verifique o nome exato e inicie o container antes de testar os fluxos:

```bash
# Listar containers Exegol existentes
docker ps -a --filter "name=exegol-" --format "table {{.Names}}\t{{.Status}}"

# Iniciar o container (substitua pelo nome do seu container)
docker start exegol-geral
```

### Localizando binários dentro do Exegol
Nas imagens do Exegol, ferramentas em Go/Python (como `subfinder`, `nuclei`, `httpx`, `naabu`) são gerenciadas via **`asdf`** e ficam em `/root/.asdf/shims`. Valide o caminho antes de montar seus workflows:

```bash
docker exec exegol-geral zsh -c 'export PATH="/root/.asdf/shims:/root/.asdf/bin:$PATH"; which subfinder nuclei httpx nmap'
```

---

## Etapa 3: Atualizar o `docker-compose.yml` do n8n

Adicione `extra_hosts` (para resolver `host.docker.internal` no Linux) e monte `~/.exegol/workspaces` em `/exegol-workspaces:ro` no serviço `n8n`:

```bash
cat << 'EOF' > ~/n8n-stack/docker-compose.yml
services:
  postgres:
    image: postgres:16-alpine
    container_name: n8n_postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h localhost -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
      interval: 5s
      timeout: 5s
      retries: 10

  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
    container_name: n8n_app
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    ports:
      - "127.0.0.1:5678:5678"
    extra_hosts:
      - "host.docker.internal:host-gateway"
    environment:
      DB_TYPE: postgresdb
      DB_POSTGRESDB_HOST: postgres
      DB_POSTGRESDB_PORT: 5432
      DB_POSTGRESDB_DATABASE: ${POSTGRES_DB}
      DB_POSTGRESDB_USER: ${POSTGRES_USER}
      DB_POSTGRESDB_PASSWORD: ${POSTGRES_PASSWORD}
      N8N_ENCRYPTION_KEY: ${N8N_ENCRYPTION_KEY}
      GENERIC_TIMEZONE: ${GENERIC_TIMEZONE}
      TZ: ${GENERIC_TIMEZONE}
      N8N_SECURE_COOKIE: "false"
      EXECUTIONS_DATA_PRUNE: "true"
      EXECUTIONS_DATA_MAX_AGE: 168
    volumes:
      - n8n_data:/home/node/.n8n
      - ${HOME}/.exegol/workspaces:/exegol-workspaces:ro

volumes:
  postgres_data:
  n8n_data:
EOF
```

### Aplicar e validar no container `n8n_app`
> **Nota:** A imagem oficial do n8n é baseada em Alpine Linux e não possui o comando `getent`. Use `grep` em `/etc/hosts`.

```bash
cd ~/n8n-stack && docker compose up -d
docker exec n8n_app grep host.docker.internal /etc/hosts && docker exec n8n_app ls -la /exegol-workspaces
```

*(Opcional — Windows com Docker Desktop + WSL 2: no Windows, `host.docker.internal` já é resolvido nativamente sem precisar de `extra_hosts`, e o volume dos workspaces deve apontar para o caminho do WSL, como `\\wsl.localhost\Arch\home\<usuario>\.exegol\workspaces:/exegol-workspaces:ro`.)*

---

## Etapa 4: Configurar a Credencial SSH no n8n

1. Exiba e copie sua chave privada no terminal:
   ```bash
   cat ~/.ssh/n8n_exegol
   ```
   *(Copie todo o bloco, incluindo `-----BEGIN OPENSSH PRIVATE KEY-----` e `-----END OPENSSH PRIVATE KEY-----`.)*

2. No painel web do n8n (`http://localhost:5678`), vá em **Credentials > Add Credential > SSH**:
   - **Authentication:** `Private Key`
   - **Host:** `host.docker.internal`
   - **Port:** `22`
   - **Username:** `<seu_usuario_linux>` (ex.: `rodrigues`)
   - **Private Key:** cole a chave privada copiada.
   - Clique em **Save**.

> **Nota sobre Firewall:** Se a conexão der *timeout* (comum quando o `ufw` ou `iptables` bloqueia pacotes vindos da interface bridge do Docker `172.16.0.0/12` para a porta `22`), libere o tráfego local:
> ```bash
> sudo ufw allow from 172.16.0.0/12 to any port 22 proto tcp 2>/dev/null || \
>   sudo iptables -I INPUT -s 172.16.0.0/12 -p tcp --dport 22 -j ACCEPT
> ```

---

## Etapa 5: Criar o Sub-Workflow de Execução no Exegol

Como o **MCP Server Trigger** aceita apenas nós do tipo *Tool* na saída inferior, o padrão recomendado é encapsular o nó **SSH** dentro de um sub-workflow dedicado por ferramenta.

1. Crie um novo workflow chamado **`Exegol - Subfinder`**.
2. Adicione o gatilho **When Executed by Another Workflow**:
   - **Input data mode:** `Define using fields below`
   - **Field:** Name = `dominio`, Type = `String`
3. Conecte um nó **SSH** (*Resource:* `Command`, *Operation:* `Execute`):
   - **Credential to connect with:** selecione a credencial SSH criada na Etapa 4.
   - **Command:** alterne o campo para a aba **Expression** (ao lado de *Fixed*) e cole:
```bash
docker exec exegol-geral zsh -c 'export PATH="/root/.asdf/shims:/root/.asdf/bin:$PATH"; subfinder -d "{{ $json.dominio.replace(/^https?:\/\//i, "").replace(/\/.*$/, "").replace(/[^a-zA-Z0-9.-]/g, "") }}" -silent | head -n 50'
```
4. Clique em **Publish** no canto superior direito.

---

## Etapa 6: Expor a Ferramenta para o Claude Code (`n8n-tools`)

1. Abra o workflow principal onde está o **MCP Server Trigger**.
2. Na parte inferior do gatilho, clique no **`+`** abaixo de **Tools** e adicione **Call n8n Workflow Tool**.
3. Preencha os parâmetros:
   - **Name:** `exegol_subfinder`
   - **Description:** `Enumera subdomínios de um domínio alvo utilizando o subfinder dentro do container Exegol.`
   - **Source:** `Database`
   - **Workflow:** selecione **`Exegol - Subfinder`** na lista.
   - **Workflow Inputs (`dominio`):** clique no **ícone de brilho (`✦`)** (*Defined by agent*) para ativar `$fromAI('dominio', ...)`.
4. Clique em **Publish** no canto superior direito.
5. No terminal do **Claude Code (`claude-fcc`)**, atualize o catálogo de ferramentas e execute o teste:
   ```text
   /mcp
   ```
   *(Selecione `n8n-tools` > `Reconnect`)*
   ```text
   Use a ferramenta exegol_subfinder do servidor n8n-tools para enumerar os subdomínios de example.com
   ```

---

## Etapa 7: Leitura de Relatórios Pesados (`Nmap` / `Nuclei` / `FFUF`)

Para scans longos ou com saída extensa, **não retorne o resultado bruto pelo `stdout` do SSH** — grave o relatório na pasta `/workspace` do container Exegol e leia diretamente pelo volume montado em `/exegol-workspaces`:

1. **No nó SSH (dentro do Exegol):**
   Salve a saída estruturada em JSONL/XML dentro de `/workspace`:
   ```bash
   docker exec exegol-geral zsh -c 'export PATH="/root/.asdf/shims:/root/.asdf/bin:$PATH"; nuclei -u "{{ $json.url.replace(/[^a-zA-Z0-9.:\/_-]/g, "") }}" -jsonl -silent -o /workspace/nuclei_scan.jsonl'
   ```

2. **No nó seguinte do n8n (`Read/Write Files from Disk`):**
   - **Operation:** `Read File(s) From Disk`
   - **File(s) Selector:** `/exegol-workspaces/geral/nuclei_scan.jsonl`
   *(Substitua `geral` pelo nome do workspace correspondente ao seu container Exegol.)*

3. **Extração / Filtro (`Extract from File` ou `Code`):**
   Processe apenas os campos relevantes (`template-id`, `severity`, `matched-at`) antes de devolver o JSON resumido ao Claude Code, economizando tokens e evitando truncamento de resposta.

---

## Troubleshooting & Armadilhas Conhecidas

| Erro / Sintoma | Causa | Solução |
| :--- | :--- | :--- |
| `Host key verification failed` ao testar SSH no terminal | Primeira conexão local com `-o BatchMode=yes` antes de gravar `localhost` em `known_hosts`. | Rode uma vez com `-o StrictHostKeyChecking=accept-new localhost whoami`. |
| `No such container` ou `Container ... is not running` | Container Exegol está parado (`Exited`). | Inicie o container no host com `docker start exegol-geral`. |
| `getent: executable file not found in $PATH` no `n8n_app` | A imagem Docker do n8n usa Alpine Linux (sem `getent`). | Use `docker exec n8n_app grep host.docker.internal /etc/hosts`. |
| `Timeout` na credencial SSH do n8n | Firewall do Arch Linux (`ufw` / `iptables`) bloqueando a bridge do Docker (`172.16.0.0/12`) na porta `22`. | Libere a sub-rede `172.16.0.0/12` para a porta `22/tcp` no host. |
| `zsh:1: parse error near ')'` no nó SSH | Nó criado via API (`n8n-builder`) deixou o campo **Command** em modo *Fixed* em vez de *Expression*. | Alterne o campo **Command** para a aba **Expression** e publique novamente. |
| `command not found: subfinder` (ou `nuclei` / `httpx`) | Execução não interativa (`zsh -c`) não carrega os shims do `asdf` automaticamente. | Adicione `export PATH="/root/.asdf/shims:/root/.asdf/bin:$PATH";` antes do comando. |
| `(eval):1: can't change option: zle` no `stderr` | Uso de `zsh -ic` (modo interativo) sem um TTY alocado pelo `docker exec`. | Troque `zsh -ic` por `zsh -c` exportando o `PATH` do `asdf` manualmente. |
| `No information about the workflow to execute found` | `Call n8n Workflow Tool` criado via API sem o objeto *Resource Locator* ou workflow ainda em rascunho. | Abra o nó na interface web, selecione o sub-workflow pela lista suspensa e clique em **Publish** nos dois fluxos. |
