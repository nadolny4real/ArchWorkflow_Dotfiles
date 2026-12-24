# dotctl - Ambiente linux compacto e funcional

<img width="1600" height="900" alt="Preview do dotctl" src="https://github.com/user-attachments/assets/b6433a88-1a10-4f8f-ad78-e642ad4c0126" />

Rice para **Arch Linux x86_64** com foco em **Hyprland** (sessão principal), suporte a **Sway** e um perfil mínimo de **i3 (X11)**.  
Instala dotfiles, pacotes e configura o **SDDM Astronaut** (tema Japanese Aesthetic) para reproduzir o ambiente gráfico em um Arch já instalado.

> **Nota:** este repositório **não** instala o sistema operacional, partições, bootloader, drivers, contas ou dados pessoais. Ele assume um Arch funcional, com rede, `sudo` e sessão de usuário.

**Repositório:** [nadolny4real/dotctl](https://github.com/nadolny4real/dotctl)

---

## Navegação

- [Ambientes gráficos](#ambientes-gráficos)
- [Antes de começar](#antes-de-começar)
- [Instalação](#instalação)
- [O que fica configurado](#o-que-fica-configurado-hyprland--fluxo-principal)
- [Atalhos](#atalhos)
- [Personalização](#pastas-e-personalização)
- [Comando `dot`](#comando-dot-atualização-e-sync)
- [Sincronizar entre máquinas](#sincronizar-hyprland-sway-e-ark-entre-máquinas)
- [Relatórios e recuperação](#relatórios)
- [Testes e manutenção](#testes-e-manutenção)
- [Guia do Sway](SWAY.md) · [Revisão / limitações](REVISAO.md)

---

## Ambientes gráficos

| Sessão | Status | Como instalar/atualizar | Observações |
|---|---|---|---|
| **Hyprland** | Principal (fluxo completo) | `bash install.sh` | Requer Hyprland 0.57+ (Lua). Inclui Waybar, Rofi, Kitty, SwayNC, Hyprlock/idle/sunset, tema, wallpapers e SDDM. |
| **Sway** | Suportado (config versionada + sync) | `bash install.sh --desktop sway` ou `dot apply --desktop sway` | Usa `packages/sway.txt` + `neovim.txt`, valida com `sway --validate` antes de aplicar. Preserva configs locais de teclado/monitor. |
| **i3 (X11)** | Perfil mínimo/alternativo | `bash tools/instalar-i3.sh` | Sem compositor/blur/animações/wallpaper; i3bar+i3status, dunst, clipmenu, i3lock, xss-lock, maim. |
| **Terminus** (opcional) | Projeto complementar (sessão TUI) | `scripts/setup.sh` no [repo Terminus](https://github.com/nadolny4real/Terminus----terminal-focused-session-for-arch) | Sessão de terminal puro (`cage` + `kitty` + `tmux` + fish, com stack TUI/CLI); instala camadas próprias e cria a entrada **Terminal Focus** no SDDM sem sobrescrever as configs do `dotctl`. |

O comando `dot` detecta a sessão alvo (`--desktop auto|hyprland|sway|both`) para selecionar os pacotes/configs corretos.

A revisão automatizada cobre instalação limpa e reexecução com comandos simulados. A validação de login pelo SDDM, renderização, teclas físicas e desbloqueio precisa ser feita numa sessão Arch real. Veja o relatório em [REVISAO.md](REVISAO.md).

### Sessão opcional: Terminus (Terminal Focus)

O [Terminus — Terminal Focus para Arch Linux](https://github.com/nadolny4real/Terminus----terminal-focused-session-for-arch) é um projeto complementar: uma sessão de terminal puro (`cage` + `kitty` + `tmux` + fish, com stack TUI/CLI para estudos e programação) que convive com o desktop configurado pelo `dotctl`. Ele não sobrescreve `kitty.conf`, `colors.conf`, `rice-arch.fish`, `keyd` nem as configurações do Neovim-IDE: usa camadas próprias (incluindo a logo Terminus como fundo do kitty, `tmux.conf`, `elinks`, Yazi e wrappers do fish), instala suas ferramentas e cria a entrada **Terminal Focus** no SDDM.

O Terminus usa o mesmo Arch com SDDM e pressupõe o `dotctl` e o Neovim-IDE já instalados; `terminal-browser` e Nerd Fonts também são instalados à parte. Para fundir a sessão ao ambiente já configurado, instale lado a lado:

```bash
git clone git@github.com:nadolny4real/Terminus----terminal-focused-session-for-arch.git ~/PROJETOS/terminal-focus-session
cd ~/PROJETOS/terminal-focus-session
scripts/setup.sh --check   # prévia sem alterações
scripts/setup.sh           # instala pacotes e implanta as configs próprias
```

Depois faça logout e escolha **Terminal Focus** no SDDM; a sessão **Hyprland** continua disponível. Para uma integração nativa ao fluxo do `dotctl`, o caminho é transformar o Terminus em um perfil opcional do `install.sh`/`dot apply` (ex.: `--desktop terminal-focus`), chamando o `scripts/setup.sh` do projeto complementar e preservando as configs do desktop principal. Até lá, a instalação lado a lado é o modo suportado.

---

## Antes de começar

1. Entre no Hyprland (ou em uma sessão funcional) como seu **usuário comum** e conecte à internet.
2. Confira a autorização de administrador:

```bash
sudo -v
```

3. Se precisar baixar o repositório, instale o Git e clone por HTTPS:

```bash
sudo pacman -Syu --needed git
git clone https://github.com/nadolny4real/dotctl.git
cd dotctl
```

> Se baixou um ZIP, extraia e abra o terminal na pasta que contém `install.sh`.

---

## Instalação

> **Fluxo simplificado:** `install.sh` faz a instalação inicial. Depois disso, o dia a dia é com `dot update` (e `dot apply` quando quiser sincronizar configs do repo).

### 1) Simular (recomendado)

```bash
bash install.sh --dry-run
```

### 2) Instalar (Hyprland, padrão)

```bash
bash install.sh
```

### 3) Instalar/aplicar Sway pelo mesmo entrypoint

```bash
bash install.sh --desktop sway
```

### O que acontece durante a instalação

- O script atualiza o Arch antes de instalar novos pacotes. Se a atualização falhar, ele aproveita os pacotes já existentes e registra os faltantes.
- A falha de uma etapa pula as dependentes e permite continuar com as independentes.
- Se a autorização do `sudo` expirar, ele pede a senha novamente no terminal.
- Ao final, você informa nome/e-mail do Git. Na criação da chave SSH, o OpenSSH pede uma frase secreta.
- A chave pública é exibida para cadastro em [GitHub → SSH and GPG keys](https://github.com/settings/keys). Teste depois com `ssh -T git@github.com`.
- A configuração principal só é publicada quando scripts e comandos essenciais estão disponíveis.
- Leia o relatório antes de aceitar o reinício. A opção de reiniciar só aparece quando não há etapas falhas ou puladas (padrão: **não**).
- No SDDM, escolha a sessão **Hyprland**.

---

## O que fica configurado (Hyprland / fluxo principal)

| Componente | Resultado |
|---|---|
| Hyprland | Lua em módulos, margens de 6/12, wobble, transparência e desfoque |
| Waybar | Três blocos arredondados, workspaces, relógio, áudio, rede, bateria, bandeja, notificações e energia |
| Rofi | Launcher e seletor dos temas Nord, Gruvbox pastel, Catppuccin Mocha e Solitude |
| Kitty | Janela flutuante centralizada, abas arredondadas, Fish e fundo translúcido |
| Thunar | Miniaturas, temas GTK e pastas Papirus que acompanham a paleta |
| Neovim | Clone do Neovim-IDE e associação dos arquivos de código ao Neovim dentro do Kitty |
| Fish | Sugestões e autocomplete, saudação oculta; função `dot` para atualização rápida |
| SwayNC | Notificações e histórico acessíveis pela Waybar |
| Wallpaper | Pack clonado, fila embaralhada e avanço automático a cada hora |
| Hyprlock | Super + L e bloqueio antes da suspensão, com o wallpaper ativo |
| Inatividade | Brilho a 20% após 5 min e tela apagada após 10 min |
| Hyprsunset | 5000 K das 18h às 7h, conforme o horário local |
| SDDM | Japanese Aesthetic com `613342.jpg` e textos brancos |
| Integração | Agente Polkit, portais GTK/Hyprland e áudio PipeWire |
| Programas | Firefox padrão, Discord, Obsidian, OpenCode, CMake, Flatpak e YTMDesktop |
| Comando `dot` | `dot update` para pull + instalação de pacotes faltantes (sem aplicar configs locais) |

**Detalhes:**
- A instalação inclui o Nordic via HTTPS. Gruvbox, Catppuccin e Solitude usam temas GTK gerados pelas mesmas paletas do rice.
- A preferência `prefer-dark` é aplicada no login e na troca de tema (temas internos de apps podem sobrepor).
- Plugins/ferramentas do Neovim são baixados na primeira abertura. Para C/C++, o projeto prepara GCC, Make, CMake, Ninja e LazyGit (e dependências do Mason).
- Plugins externos do Neovim não têm versões congeladas neste repo: novas instalações podem baixar revisões diferentes.

### Sway e i3 (estado atual)

- **Sway**: dotfiles próprios em `dotfiles/sway/` (Waybar, Rofi, scripts, portais, tema), lista de pacotes em `packages/sway.txt` e guia em [SWAY.md](SWAY.md). O sync valida a config com `sway --validate` antes de aplicar.
- **i3**: sessão mínima em X11 via `tools/instalar-i3.sh` (script autônomo), com foco em simplicidade (sem compositor/efeitos).

---

## Atalhos

| Atalho | Ação |
|---|---|
| `Super + Q` | Fechar janela |
| `Super + W` | Alternar janela flutuante |
| `Super + F` | Alternar tela cheia |
| `Super + E` | Thunar |
| `Super + Enter` | Kitty |
| `Super + Shift + Enter` | Navegador padrão |
| `Super + Espaço` | Aplicativos no Rofi |
| `Super + Shift + Espaço` | Escolher tema |
| `Super + Shift + W` | Escolher wallpaper fixo no Rofi (com miniaturas) |
| `Super + .` | Próximo wallpaper (também fica fixo) |
| `Super + ,` | Wallpaper anterior (também fica fixo) |
| `Super + Shift + S` | Captura de região para a área de transferência |
| `Super + L` | Bloquear a sessão |
| `Super + setas` | Mudar foco |
| `Super + Shift + setas` | Mover janela |
| `Super + 1–9` | Trocar workspace |
| `Super + Shift + 1–9` | Mover a janela para o workspace |
| `Super + botão esquerdo` | Arrastar janela |
| `Super + botão direito` | Redimensionar janela |
| Teclas físicas | Volume, mudo e brilho |

> Na máquina usada para desenvolver este rice, `Super + Shift + Espaço` funciona com o **Shift direito**. O atalho aceita ambos os Shifts, mas certas combinações podem depender do teclado.

O menu de energia pede confirmação para sair, reiniciar e desligar. O botão de rede abre o gerenciador quando o NetworkManager já está ativo. O instalador preserva o serviço de rede existente.

---

## Pastas e personalização

Os caminhos abaixo assumem as variáveis XDG padrão.

| Local | Conteúdo |
|---|---|
| `~/.config/hypr/` | Configuração e scripts da sessão |
| `~/.config/waybar/`, `~/.config/rofi/` | Barra e menus |
| `~/.config/kitty/` | Terminal |
| `~/.config/fish/conf.d/rice-arch.fish` | Preferências portáteis do Fish |
| `~/.local/share/rice-arch/Wallpapers_Pack/wallpapers` | Wallpapers |
| `~/.local/share/themes/Nordic` | Tema GTK Nord |
| `~/.local/share/icons/Rice-Arch-Icons-*` | Pastas coloridas com herança Papirus |
| `~/.local/state/rice-arch/instalacao.*` | Relatórios e backups |

Edite o arquivo correspondente em `dotfiles/` para levar uma mudança às próximas instalações. O instalador faz backup dos dotfiles que substituir. Ele preserva um clone existente do Neovim-IDE com a mesma URL (incluindo edições locais). Para atualizar clones existentes de wallpapers ou Neovim, revise as mudanças locais e use Git dentro de cada clone.

### Wallpaper fixo

O wallpaper não muda sozinho e não depende do tema ativo. Todas as imagens (`png`, `jpg`, `jpeg`, `webp`) em `~/.local/share/rice-arch/Wallpapers_Pack/wallpapers/` — raiz e subpastas — aparecem no menu:

```text
~/.local/share/rice-arch/Wallpapers_Pack/wallpapers/
├── 613342.jpg          # Preservado para o SDDM
├── nord/
├── gruvbox/
├── catppuccin/
└── solitude/
```

- `Super + Shift + W` escolhe um wallpaper fixo; o caminho fica salvo em `~/.config/hypr/wallpaper` (Hyprland) ou `~/.config/sway/wallpaper` (Sway) e é reaplicado no login.
- `Super + .` / `Super + ,` percorrem manualmente a lista completa e também fixam a imagem escolhida.
- Trocar o tema (`Super + Shift + Espaço`) altera apenas as cores, nunca o wallpaper.

Para atualizar apenas a integração de wallpapers numa máquina já instalada (a partir do repo):

```bash
config="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
backup=$(mktemp -d "$config/backup-wallpapers.XXXXXXXX")
cp -a "$config/scripts/theme.sh" "$config/scripts/wallpaper.sh" "$backup/"
install -m 755 dotfiles/hypr/scripts/{theme,wallpaper}.sh "$config/scripts/"
```

Se houver um processo antigo de rotação em execução, encerre-o; para Sway, atualize também `~/.config/sway/scripts/wallpaper.py` e `~/.config/sway/scripts/start-session.sh` (ou execute `dot apply --desktop sway`).

### Monitores opcionais (Hyprland)

A sessão usa detecção automática. Para um arranjo específico, crie `~/.config/hypr/modules/monitors.local.lua`. O arquivo principal o carrega por último, se existir. O instalador o preserva (equivalente no repo fica no `.gitignore`).

O layout do teclado é lido do X11 configurado pelo `localectl`, quando disponível. Se apenas o mapa do console estiver configurado, confira o layout dentro do Hyprland.

### Caps Lock e Esc em todos os teclados (keyd)

O instalador configura o `keyd` para transformar **Caps Lock em Esc** e **Esc na tecla de aspas** (também vale fora do Hyprland).

Para aplicar numa máquina já instalada:

```bash
sudo pacman -Syu --needed keyd
sudo bash system/keyd/apply.sh
```

Se você já usa outra configuração do keyd, adicione `capslock = esc` e `esc = apostrophe` na seção `[main]` do perfil desejado. Valide com `sudo keyd check` e recarregue com `sudo keyd reload`.

---

## Comando `dot` (atualização e sync)

O repo tem um único comando de manutenção: `dot`.

```bash
dot update                 # pull + instala pacotes faltantes (sem mexer em configs locais)
dot check                  # prévia do que seria aplicado
dot apply                  # aplica configs do repo (com backup) + instala pacotes faltantes
dot apply --desktop sway   # aplica para Sway
```

### `dot update` (seguro / dia a dia)

- `git pull --ff-only` no repositório;
- detecta pacotes faltantes declarados pelo repo (`packages/*.txt`, conforme a sessão);
- instala apenas o que falta com `sudo pacman -Syu --needed -- <pacotes>`;
- atualiza o próprio comando em `~/.local/bin/dot`.

**Não** aplica configs locais (`~/.config`, `~/.local/share`) e não sobrescreve ajustes da máquina.

### `dot apply` (sync de configs, com backup)

- instala pacotes faltantes;
- aplica configs do repo na máquina (staging, valida Sway quando aplicável, backup em `~/.local/state/rice-arch/atualizacao-XXXXXX`);
- preserva arquivos locais marcados como locais (ex.: `hypr/modules/input.lua`, `hypr/modules/monitors.local.lua`, `sway/local.conf`, `sway/config.d/input.conf`).

Use `dot check` antes para ver a prévia.

### Bootstrap em um PC atrasado (sem o `dot` instalado)

Faça isso **uma vez** (não mexe nas configs locais):

```bash
cd ~/dotctl
git pull --ff-only
install -m 755 ./dot ~/.local/bin/dot
mkdir -p ~/.config/fish/functions
install -m 644 ./dotfiles/fish/functions/dot.fish ~/.config/fish/functions/dot.fish
```

Depois abra um novo terminal (ou `exec fish`) e use:

```bash
dot update
```

Observações:
- `~/.local/bin` precisa estar no `PATH` (o script avisa se não estiver).
- Se o clone não estiver em `~/dotctl`, defina `DOTFILES_REPO=/caminho/do/clone`.
- Se houver mudanças locais no clone, o `dot update` não força merge (tenta fast-forward e falha com a mensagem do Git se não for possível).

---

## Sincronizar Hyprland, Sway e Ark entre máquinas

Este fluxo é para **publicar/aplicar configurações** (dotfiles) entre máquinas (diferente do `dot update`).

### Publicar (máquina de origem)

```bash
dot publish
```

O publicador coleta configurações do Hyprland e do Sway presentes na máquina (Waybar, Rofi, Kitty, scripts, paletas e regras flutuantes). Também coleta margens, fontes e bordas reconhecidas de `sway/local.conf` para `sway/config.d/preferences.conf`. Teclado e monitores locais são preservados. Arquivos temporários do Neovim, históricos do Ark e filas de wallpapers ficam fora. O helper `tools/configurar-ark.py` recria o desktop do Ark, Qt e KDE na máquina de destino.

### Aplicar (outra máquina)

```bash
dot check    # prévia
dot apply    # aplica com backup
```

A detecção automática (`--desktop auto`, padrão) atualiza as sessões que já têm arquivos de configuração. Para instalar o Sway pela primeira vez na outra máquina:

```bash
dot apply --desktop sway
```

Os arquivos substituídos e as configurações Qt/KDE ficam em `~/.local/state/rice-arch/atualizacao-XXXXXX`. Reabra o Ark após atualizar. Reinicie a sessão para carregar scripts que já estavam executando em segundo plano.

---

## Relatórios

O caminho da execução aparece no terminal. Abra o arquivo `resumo.tsv`:

```bash
cat ~/.local/state/rice-arch/instalacao.*/resumo.tsv
```

| Status | Significado |
|---|---|
| `OK` | Etapa concluída |
| `JA_PRONTO` | Estado esperado já estava presente |
| `FALHOU` | O detalhe aponta para o log daquela etapa |
| `PULADO` | Faltou uma dependência ou interação no terminal |

Código de saída: `0` (completo), `1` (falhas), `2` (etapas puladas). Uma execução sem terminal pula nome/e-mail e chave SSH.

Antes de reiniciar, confira especialmente: `hyprland-versao`, `desktop-config`, `hyprland-config`, `wallpaper-config`, `lock-config`, `sddm-tema` e `sddm-servico`.

---

## Recuperação e problemas comuns

### A interface não abriu

Acesse um TTY com **Ctrl + Alt + F3** e entre com seu usuário:

```bash
systemctl status sddm --no-pager
journalctl -b -u sddm --no-pager
```

Para desabilitar o tema personalizado do SDDM:

```bash
sudo mv /etc/sddm.conf.d/90-rice-arch.conf /etc/sddm.conf.d/90-rice-arch.conf.disabled
```

Após salvar seu trabalho, reinicie para testar o login com o tema padrão.

### Restaurar o arquivo principal do Hyprland

```bash
ls -dt ~/.local/state/rice-arch/instalacao.*
# substitua EXECUCAO pelo nome real da pasta escolhida
cp ~/.local/state/rice-arch/EXECUCAO/backup/hypr/hyprland.lua ~/.config/hypr/hyprland.lua
```

Confira se o backup existe antes de copiar. Backups de outros dotfiles seguem a mesma estrutura relativa. Depois de entrar na sessão, consulte `hyprctl configerrors`.

### Conflito de tema do SDDM

O SDDM lê `/usr/lib/sddm/sddm.conf.d`, depois `/etc/sddm.conf.d` e por último `/etc/sddm.conf`. Um `Current` ou `ThemeDir` posterior pode sobrepor o rice; nesse caso, `sddm-tema` falha e `sddm-servico` é pulado. Revise o arquivo apontado no log (o instalador não apaga preferências conflitantes).

### Diagnóstico rápido

| Sintoma | Como investigar |
|---|---|
| Pacman falhou | Leia `atualizacao.log` e o log do pacote; resolva rede/mirrors/transação pendente. |
| Download falhou | Confira o log de clone e a conexão (dependentes aparecem como puladas). |
| SDDM com cores/fundo incorretos | `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/rice-arch-astronaut/` |
| Falta de wallpaper | `bash ~/.config/hypr/scripts/wallpaper.sh apply` e `hyprctl hyprpaper listactive` |
| Tema GTK antigo em janela aberta | Feche e reabra o app; confira `gsettings get org.gnome.desktop.interface gtk-theme` |
| Sem miniaturas no Thunar | Confira `thunar-miniaturas` no relatório e as preferências do Thunar. |
| Arquivo de código não abre no Neovim | `xdg-mime query default text/x-lua` e `kitty nvim -- caminho/do/arquivo.lua` |
| Firefox claro | Confira `gsettings get org.gnome.desktop.interface color-scheme` e use tema automático no Firefox. |
| Sem controle de brilho | `brightnessctl -c backlight info` (sem backlight controlável, a redução é ignorada; desligamento aos 10 min segue). |
| Ferramenta do Neovim falhou | Abra `:checkhealth`, `:Lazy` e `:Mason`. |
| Janela gráfica não pede senha | `systemctl --user status hyprpolkitagent.service` |
| Screen sharing/portal falha | `journalctl --user -b -u xdg-desktop-portal` e confira o ambiente Wayland. |

---

## Testes e manutenção

Execute a suíte (use Bash, inclusive no Fish):

```bash
bash tests/run.sh
```

Para conferir também os parsers reais dos quatro temas (sem iniciar outra sessão nem alterar configs pessoais):

```bash
RICE_NATIVE_TESTS=1 bash tests/run.sh
```

O modo nativo exige Hyprland, Kitty, Fish, GTK3, libxkbcommon e desktop-file-utils instalados. Ele valida também a compilação de mapas XKB completos US e BR após o remapeamento. GTK3 pode emitir avisos por falta de tela; aceitação de CSS não comprova aparência. Rofi, autenticação, SDDM, suspensão e drivers precisam de teste gráfico na máquina de destino.

### Estrutura do repositório

| Caminho | Responsabilidade |
|---|---|
| `install.sh` | Instalação completa (Hyprland por padrão; `--desktop sway` delega para `dot apply`) |
| `dot` | Comando único de manutenção: `update`, `check`, `apply`, `publish` |
| `tools/instalar-i3.sh` | Instalador separado do perfil mínimo i3/X11 |
| `packages/*.txt` | Programas instalados pelo pacman (`desktop`, `sway`, `neovim`) |
| `lib/` | Etapas da instalação (pacotes, dotfiles, SDDM, integração, etc.) |
| `dotfiles/` | Configurações versionadas (Hyprland, Sway, Waybar, Rofi, Kitty, Fish, etc.) |
| `tools/sync-configs.py` | Coleta/aplica dotfiles e calcula pacotes por sessão |
| `system/` | Configurações de sistema (ex.: keyd) |
| `tests/` | Regressões e instalação simulada |

Após alterar os arquivos: rode os testes, revise `git diff` e faça o commit. Confirme na sessão real o recurso alterado antes de reproduzir a instalação em outra máquina.

---

<p align="center">
  Feito para uso pessoal no Arch Linux · <a href="https://github.com/nadolny4real/dotctl">GitHub</a>
</p>
