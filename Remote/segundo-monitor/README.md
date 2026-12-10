# Segundo Monitor Estendido Sem Fio (Linux Hyprland e Windows) com Sunshine e Moonlight

Guia completo para transformar qualquer dispositivo secundário (**notebook Windows, notebook Linux, tablet ou celular**) em um **segundo monitor estendido sem fio** (com área de trabalho independente, arraste de janelas e workspaces dedicados) utilizando **Sunshine**, **Moonlight** e **Tailscale**.

---

## 1. Como funciona a arquitetura do Segundo Monitor Estendido?

Por padrão, o Sunshine espelha o monitor físico principal do computador. Para criar uma **extensão de tela real** (onde você pode arrastar janelas de um monitor para o outro ou manter programas separados em cada tela), o sistema operacional precisa criar uma **saída de vídeo virtual (Headless / Virtual Display)** e o Sunshine deve ser apontado para capturar exclusivamente essa nova saída:

1. **Saída de Vídeo Virtual no Host:**
   * **No Linux (Hyprland):** O próprio compositor Wayland cria saídas virtuais nativamente via `hyprctl output create headless` (gerando a interface `HEADLESS-2`), sem precisar de adaptadores HDMI dummy físicos.
   * **No Windows:** Como o Windows não cria monitores virtuais nativamente sem hardware conectado, utiliza-se o driver open-source **Virtual Display Driver (VDD)** da MikeTheTech para simular um monitor virtual com resolução e taxa de atualização personalizadas.
2. **Automação de Ciclo de Vida no Sunshine:**
   * Se o monitor virtual ficar ativo 24 horas por dia, janelas podem abrir nele mesmo quando o notebook/tablet estiver desligado. Configurando os comandos **Fazer** (*Do Command*) e **Desfazer** (*Undo Command*) no Sunshine, o monitor virtual é **criado automaticamente no instante em que você abre o Moonlight** e **removido quando você encerra a transmissão**, devolvendo todas as janelas para o monitor principal.

---

## 2. Configuração no Host Linux (Arch Linux + Hyprland)

> **Pré-requisito:** Ter o **Sunshine**, **Moonlight** e **Tailscale** já instalados e pareados conforme o guia principal de Acesso Remoto.

### 2.1. Teste manual da saída virtual (`HEADLESS-2`)

Abra o terminal no Arch Linux e execute os comandos abaixo para criar o monitor virtual, definir a resolução da tela do dispositivo cliente (ex.: `1920x1080@60` ou `1366x768@60`) e confirmar os nomes das saídas:

```bash
# 1. Criar a saída virtual no Hyprland
hyprctl output create headless

# 2. Definir resolução, posição e escala (auto = posiciona à direita do monitor principal)
hyprctl keyword monitor "HEADLESS-2,1920x1080@60,auto,1"

# 3. Listar monitores ativos para confirmar o nome exato (ex.: HDMI-A-1 e HEADLESS-2)
hyprctl monitors | grep -E "Monitor|at"
```

#### Ajustando a posição e a resolução do segundo monitor

Substitua o parâmetro `auto` conforme a posição física do seu notebook/tablet em relação ao monitor principal (`HDMI-A-1` em `1920x1080`):

| Posição desejada do Segundo Monitor | Comando `hyprctl keyword monitor` |
| :--- | :--- |
| **À direita** do monitor principal | `hyprctl keyword monitor "HEADLESS-2,1920x1080@60,1920x0,1"` (ou `auto`) |
| **À esquerda** do monitor principal | `hyprctl keyword monitor "HEADLESS-2,1920x1080@60,-1920x0,1"` |
| **Acima** do monitor principal | `hyprctl keyword monitor "HEADLESS-2,1920x1080@60,0x-1080,1"` |
| **Abaixo** do monitor principal | `hyprctl keyword monitor "HEADLESS-2,1920x1080@60,0x1080,1"` |
| **Notebook com tela 1366x768 (à direita)** | `hyprctl keyword monitor "HEADLESS-2,1366x768@60,1920x0,1"` |

> **Dica para telas pequenas (ex.: celular ou tablet):** Aumente o último número (escala) de `1` para `1.25` ou `1.5` (ex.: `HEADLESS-2,1920x1080@60,auto,1.5`) para deixar textos e barras legíveis sem precisar dar zoom.

### 2.2. Apontar o Sunshine para capturar apenas o `HEADLESS-2`

Configure o Sunshine para transmitir exclusivamente a saída virtual em vez do monitor físico:

* **Pelo Painel Web:**
  1. Acesse `https://localhost:47990` > **Configuração** > **Áudio/Vídeo**.
  2. No campo **Nome da saída** (*Output Name*), digite `HEADLESS-2`.
  3. Clique em **Salvar** e depois em **Aplicar**.

* **Ou pelo Terminal:**
  ```bash
  sed -i '/^output_name/d' ~/.config/sunshine/sunshine.conf
  echo "output_name = HEADLESS-2" >> ~/.config/sunshine/sunshine.conf
  pkill -9 sunshine; nohup sunshine >/tmp/sunshine.log 2>&1 &
  ```

> **Como voltar a espelhar o monitor principal no futuro:** Basta apagar o valor do campo **Nome da saída** no painel web (`https://localhost:47990` > **Configuração** > **Áudio/Vídeo**) ou rodar `sed -i '/^output_name/d' ~/.config/sunshine/sunshine.conf` e reiniciar o Sunshine.

### 2.3. Automatizar criação e remoção do monitor no Sunshine (Linux)

Para que o monitor virtual só exista enquanto você estiver conectado pelo Moonlight (e desbloqueie o `hyprlock` automaticamente caso a tela esteja trancada):

1. Acesse `https://localhost:47990` > **Configuração** > **Geral** > **Preparação de Comandos**.
2. Clique em **Adicionar** e preencha os campos abaixo:

* **Fazer comando (*Do Command*):**
  ```bash
  sh -c 'pkill -USR1 hyprlock || true; hyprctl monitors | grep -q HEADLESS-2 || hyprctl output create headless; sleep 1; hyprctl keyword monitor "HEADLESS-2,1920x1080@60,auto,1"; for ws in 6 7 8 9 10; do hyprctl dispatch moveworkspacetomonitor $ws HEADLESS-2 2>/dev/null || true; done'
  ```

* **Desfazer comando (*Undo Command*):**
  ```bash
  hyprctl output remove HEADLESS-2
  ```

3. Clique em **Salvar** no final da página e em **Aplicar** no topo.

---

## 3. Regras Avançadas no Hyprland (Workspaces Fixos, Janelas e Atalhos)

Para evitar que janelas abram no monitor errado ou que workspaces fiquem bagunçados ao conectar e desconectar o segundo monitor, adicione as regras abaixo na sua configuração do Hyprland.

### 3.1. Configuração em Lua (`~/.config/hypr/*.lua`)

Adicione o bloco completo abaixo no seu arquivo de configuração Lua do Hyprland (substitua `HDMI-A-1` pelo nome do seu monitor principal caso seja diferente):

```lua
-- ==============================================================================
-- CONFIGURAÇÃO DE SEGUNDO MONITOR VIRTUAL (HEADLESS-2)
-- ==============================================================================

-- 1. Fixar workspaces 1 a 5 no monitor principal (HDMI-A-1)
for i = 1, 5 do
  local default_flag = (i == 1) and ", default:true" or ""
  os.execute(string.format('hyprctl keyword workspace "%d, monitor:HDMI-A-1%s"', i, default_flag))
end

-- 2. Fixar workspaces 6 a 10 no monitor estendido (HEADLESS-2)
for i = 6, 10 do
  local default_flag = (i == 6) and ", default:true" or ""
  os.execute(string.format('hyprctl keyword workspace "%d, monitor:HEADLESS-2%s"', i, default_flag))
end

-- 3. Atalho para alternar manualmente o monitor virtual (Super + M)
os.execute([[hyprctl keyword bind "SUPER, M, exec, sh -c 'if hyprctl monitors | grep -q HEADLESS-2; then hyprctl output remove HEADLESS-2; else hyprctl output create headless && sleep 0.5 && hyprctl keyword monitor \"HEADLESS-2,1920x1080@60,auto,1\"; fi'"]])

-- 4. Atalho para enviar a janela ativa direto para o segundo monitor (Super + Shift + M)
os.execute('hyprctl keyword bind "SUPER SHIFT, M, movewindow, mon:HEADLESS-2"')

-- 5. Regras de janelas: programas que devem abrir automaticamente no segundo monitor
-- Descubra o "class" exato de qualquer app rodando: hyprctl clients | grep -E "class:|title:"
local apps_segundo_monitor = {
  "^(zen.*)$",           -- Zen Browser
  "^([Oo]pen[Bb]ot.*)$", -- OpenBot
}

for _, app_class in ipairs(apps_segundo_monitor) do
  -- Abre no HEADLESS-2 quando conectado (se desconectado, abre normalmente no monitor principal)
  os.execute(string.format('hyprctl keyword windowrulev2 "monitor HEADLESS-2, class:%s"', app_class))
end

-- Exemplo opcional: enviar um app sempre para um workspace específico do segundo monitor em segundo plano
-- os.execute('hyprctl keyword windowrulev2 "workspace 7 silent, class:^(discord)$"')
```

### 3.2. Equivalente para configuração tradicional (`~/.config/hypr/hyprland.conf`)

Caso utilize o arquivo `.conf` padrão em vez de Lua, utilize estas linhas:

```ini
# Workspaces 1 a 5 no monitor principal
workspace = 1, monitor:HDMI-A-1, default:true
workspace = 2, monitor:HDMI-A-1
workspace = 3, monitor:HDMI-A-1
workspace = 4, monitor:HDMI-A-1
workspace = 5, monitor:HDMI-A-1

# Workspaces 6 a 10 no monitor estendido
workspace = 6, monitor:HEADLESS-2, default:true
workspace = 7, monitor:HEADLESS-2
workspace = 8, monitor:HEADLESS-2
workspace = 9, monitor:HEADLESS-2
workspace = 10, monitor:HEADLESS-2

# Atalhos de controle do segundo monitor
bind = SUPER, M, exec, sh -c 'if hyprctl monitors | grep -q HEADLESS-2; then hyprctl output remove HEADLESS-2; else hyprctl output create headless && sleep 0.5 && hyprctl keyword monitor "HEADLESS-2,1920x1080@60,auto,1"; fi'
bind = SUPER SHIFT, M, movewindow, mon:HEADLESS-2

# Regras de janela para abrir direto no HEADLESS-2
windowrulev2 = monitor HEADLESS-2, class:^(zen.*)$
windowrulev2 = monitor HEADLESS-2, class:^([Oo]pen[Bb]ot.*)$
```

### 3.3. Como descobrir o `class` de qualquer aplicativo no Hyprland

Para adicionar novos programas à lista `apps_segundo_monitor`, abra o programa desejado e execute no terminal:

```bash
hyprctl clients | grep -E "class:|title:"
```

Copie o texto exibido na frente de `class:` e adicione na lista Lua seguindo o padrão `"^(nome_da_classe)$"`.

---

## 4. Configuração no Host Windows (Usando um PC Windows como Host Estendido)

Caso você queira fazer o processo inverso ou usar um **PC/Notebook Windows como host** estendendo a tela para outro dispositivo via Moonlight, o Windows precisa de um driver de monitor virtual.

### 4.1. Instalar o Virtual Display Driver (VDD) no Windows

1. Baixe a última versão do **Virtual Display Driver (VDD)** pelo PowerShell via `winget` ou pelo repositório oficial (`github.com/VirtualDrivers/Virtual-Display-Driver`):
   ```powershell
   winget install MikeTheTech.VirtualDisplayDriver
   ```
2. Caso prefira a instalação manual via Gerenciador de Dispositivos:
   * Extraia o pacote baixado para `C:\IddSampleDriver\`.
   * Abra o **Gerenciador de Dispositivos** (`Win + X` > Gerenciador de Dispositivos), clique em **Adaptadores de vídeo** > menu **Ação** > **Adicionar hardware herdado**.
   * Escolha **Instalar o hardware que eu selecionar manualmente (Avançado)** > **Adaptadores de vídeo** > **Com Disco...** e aponte para o arquivo `.inf` dentro de `C:\IddSampleDriver\`.
3. Configure as resoluções suportadas editando o arquivo `C:\IddSampleDriver\option.txt` (ex.: adicionando `1920, 1080, 60` ou `1366, 768, 60`).

### 4.2. Configurar o Sunshine no Windows para capturar o Monitor Virtual

1. Instale o **Sunshine para Windows** (`winget install LizardByte.Sunshine`) e acesse `https://localhost:47990`.
2. Abra o terminal/PowerShell no Windows e execute o comando de diagnóstico do Sunshine para descobrir o ID do monitor virtual criado:
   ```powershell
   & "C:\Program Files\Sunshine\tools\dxgi-info.exe"
   ```
3. Identifique o **Output Name** correspondente ao monitor virtual (geralmente `\\.\DISPLAY2`).
4. No painel web do Sunshine (`https://localhost:47990`), acesse **Configuration** > **Audio/Video**, cole `\\.\DISPLAY2` no campo **Output Name**, clique em **Save** e depois em **Apply**.
5. No Windows, pressione `Win + P` e selecione **Estender** (*Extend*) para que o monitor virtual atue como segunda tela independente em vez de duplicar a tela principal.

---

## 5. Uso Prático no Cliente (Notebook Windows / Linux / Tablet)

1. Conecte o **Tailscale** tanto no Host quanto no Cliente.
2. Abra o **Moonlight** no dispositivo secundário e clique em **Desktop**.
3. **Dicas de produtividade com duas telas:**
   * **Manter teclado/mouse locais no notebook Windows:** Nas configurações do Moonlight no Windows, deixe **Capture system keyboard shortcuts** em **Only in fullscreen** (ou pressione `Ctrl + Alt + Shift + Z` para liberar o cursor do notebook sempre que quiser usar programas locais do Windows lado a lado).
   * **Alternar entre tela cheia e janela no notebook:** Pressione `Ctrl + Alt + Shift + X`.
   * **Encerrar a extensão de tela:** Pressione `Ctrl + Alt + Shift + Q` no Moonlight. No Arch Linux, o `Undo Command` do Sunshine removerá o `HEADLESS-2` automaticamente e trará todas as janelas abertas de volta para os workspaces 1–5 do monitor principal sem fechar nada.
