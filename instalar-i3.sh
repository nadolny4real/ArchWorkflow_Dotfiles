#!/usr/bin/env bash
# Instala e configura uma sessão i3 mínima em X11.
#
# Características:
#   - sem compositor (sem picom, blur, sombras ou animações);
#   - sem wallpaper (fundo sólido);
#   - sem AUR;
#   - atalhos equivalentes aos do Sway/Hyprland;
#   - i3bar + i3status, dunst, clipmenu, i3lock, xss-lock e maim.
#
# Uso:
#   bash instalar-i3.sh                 # instala pacotes e grava as configs
#   bash instalar-i3.sh --yes           # sem confirmação
#   bash instalar-i3.sh --config-only   # só regrava as configs do usuário
#   bash instalar-i3.sh --dry-run       # mostra o que seria feito
set -euo pipefail

config_root=${XDG_CONFIG_HOME:-$HOME/.config}
stamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$config_root/i3-backup-$stamp"

assume_yes=0
config_only=0
dry_run=0

packages=(
    i3-wm
    i3status
    xorg-server
    xf86-input-libinput
    dunst
    libnotify
    xorg-xset
    xorg-xsetroot
    xss-lock
    i3lock
    clipmenu
    xclip
    maim
    slop
    xprintidle
    rofi
    brightnessctl
    gammastep
    polkit-kde-agent
    xdg-desktop-portal-gtk
    xdg-utils
)

die() {
    printf 'ERRO: %s\n' "$*" >&2
    exit 1
}

warn() {
    printf 'AVISO: %s\n' "$*" >&2
}

info() {
    printf '\n==> %s\n' "$*"
}

usage() {
    cat <<'EOF'
Uso: bash instalar-i3.sh [opções]

Opções:
  -y, --yes           Não pede confirmação.
      --config-only   Não instala pacotes nem altera /etc; só grava as
                      configurações do usuário em ~/.config.
  -n, --dry-run       Mostra pacotes e arquivos, sem alterar nada.
  -h, --help          Mostra esta ajuda.
EOF
}

for argument in "$@"; do
    case "$argument" in
        -y | --yes) assume_yes=1 ;;
        --config-only) config_only=1 ;;
        -n | --dry-run) dry_run=1 ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            die "Opção desconhecida: $argument (use --help)."
            ;;
    esac
done

if ((EUID == 0)); then
    die "Execute como usuário comum. O script usa sudo apenas para o pacman e /etc."
fi

if ((!config_only && !dry_run)); then
    command -v pacman >/dev/null 2>&1 || die "pacman não encontrado. Este script é para Arch Linux."
    command -v sudo >/dev/null 2>&1 || die "sudo não encontrado."
fi

if ((dry_run)); then
    printf 'Pacotes que seriam instalados:\n'
    printf '  %s\n' "${packages[@]}"
    printf '\nArquivos que seriam gravados em %s:\n' "$config_root"
    printf '  i3/config e i3/config.d/*.conf\n'
    printf '  i3/scripts/*.sh\n'
    printf '  i3status/config\n'
    printf '  dunst/dunstrc\n'
    printf '  gammastep/config.ini\n'
    printf '  xdg-desktop-portal/i3-portals.conf\n'
    printf '\nAlteração em /etc (fora do --config-only):\n'
    printf '  /etc/X11/xorg.conf.d/30-touchpad.conf (tap e disable-while-typing)\n'
    exit 0
fi

if ((!config_only && !assume_yes)); then
    printf 'Isto vai instalar i3 e substituir configurações existentes em %s\n' "$config_root"
    printf '(os arquivos antigos serão copiados para %s).\n' "$backup_dir"
    read -r -p 'Continuar? [s/N] ' answer
    [[ $answer =~ ^[sSyY]$ ]] || {
        printf 'Cancelado.\n'
        exit 0
    }
fi

# ---------------------------------------------------------------------------
# Backup
# ---------------------------------------------------------------------------

backup_path() {
    local path=$1 relative
    [[ -e $path || -L $path ]] || return 0
    relative=${path#"$HOME"/}
    mkdir -p -- "$backup_dir/$(dirname -- "$relative")"
    cp -a -- "$path" "$backup_dir/$relative"
    backup_made=1
    printf 'Backup: %s -> %s\n' "$path" "$backup_dir/$relative"
}

backup_user_configs() {
    backup_made=0
    backup_path "$config_root/i3"
    backup_path "$config_root/i3status"
    backup_path "$config_root/dunst"
    backup_path "$config_root/gammastep"
    backup_path "$config_root/xdg-desktop-portal"
}

# ---------------------------------------------------------------------------
# Geração de arquivos
# ---------------------------------------------------------------------------

write_file() {
    local path=$1 mode=$2 tmp
    mkdir -p -- "$(dirname -- "$path")"
    tmp=$(mktemp)
    sed -e "s|@HOME@|$HOME|g" -e "s|@CONFIG@|$config_root|g" >"$tmp"
    install -m "$mode" -- "$tmp" "$path"
    rm -f -- "$tmp"
}

write_configs() {
    info "Gravando configurações em $config_root"

    write_file "$config_root/i3/config" 0644 <<'I3CONFIG'
# i3 mínimo em X11 — gerado por instalar-i3.sh
#
# Sem compositor, sem wallpaper, sem animações.
# Para recarregar: Super+Shift+r. Para reiniciar o i3: i3-msg restart.

set $mod Mod4
set $root @CONFIG@/i3

font pango:JetBrainsMono Nerd Font 11
default_border pixel 2
default_floating_border pixel 2
gaps inner 0
gaps outer 0
workspace_auto_back_and_forth no
focus_follows_mouse yes
floating_modifier $mod
tiling_drag modifier

# Cores do tema atual (fundo escuro, texto claro, destaque azul-acinzentado).
client.focused          #a5afb4 #101315 #d9dbdc #a5afb4 #a5afb4
client.focused_inactive #101315 #101315 #d9dbdc #101315 #101315
client.unfocused        #101315 #101315 #d9dbdc #101315 #101315
client.urgent           #f38ba8 #101315 #101315 #f38ba8 #f38ba8

include @CONFIG@/i3/config.d/*.conf

bar {
    status_command @CONFIG@/i3/scripts/status.sh
    position top
    font pango:JetBrainsMono Nerd Font 10
    workspace_buttons yes
    strip_workspace_numbers no
    tray_output primary
    colors {
        background #101315
        statusline #d9dbdc
        separator  #2a2e33
        focused_workspace  #a5afb4 #a5afb4 #101315
        active_workspace   #101315 #101315 #d9dbdc
        inactive_workspace #101315 #101315 #8a8f94
        urgent_workspace   #f38ba8 #f38ba8 #101315
        binding_mode       #f38ba8 #f38ba8 #101315
    }
}
I3CONFIG

    write_file "$config_root/i3/config.d/00-window-rules.conf" 0644 <<'I3RULES'
# Regras de janela. No X11 só existe class/instance (app_id é Wayland).

for_window [class="(?i)^(kitty|nm-connection-editor|blueman-manager|pavucontrol|org[.]pulseaudio[.]pavucontrol)$"] floating enable, resize set width 70 ppt height 65 ppt, move position center

# Terminais com class própria (Neovim, OpenCode) seguem o layout normal.
for_window [class="(?i)^(nvim|opencode)$"] floating disable

for_window [class="(?i)^(org[.]kde[.]ark|ark)$"] floating enable, resize set width 70 ppt height 65 ppt, move position center
I3RULES

    write_file "$config_root/i3/config.d/10-bindings.conf" 0644 <<'I3BIND'
# Atalhos equivalentes aos do Sway. Onde o Sway usava --to-code nos números,
# aqui usamos bindsym normal: no X11 o keycode físico já é resolvido pelo grab.

# Janelas
bindsym $mod+q kill
bindsym $mod+w floating toggle
bindsym $mod+f fullscreen toggle
bindsym $mod+Left focus left
bindsym $mod+Right focus right
bindsym $mod+Up focus up
bindsym $mod+Down focus down
bindsym $mod+Shift+Left move left
bindsym $mod+Shift+Right move right
bindsym $mod+Shift+Up move up
bindsym $mod+Shift+Down move down

# Aplicativos e ferramentas da sessão
bindsym $mod+e exec --no-startup-id thunar
bindsym $mod+Return exec --no-startup-id kitty
bindsym $mod+space exec --no-startup-id rofi -show drun
bindsym $mod+Shift+Return exec --no-startup-id $root/scripts/browser.sh
bindsym $mod+l exec --no-startup-id i3lock -c 101315
bindsym $mod+Shift+s exec --no-startup-id $root/scripts/screenshot.sh
bindsym $mod+v exec --no-startup-id $root/scripts/clipboard.sh
# Extra: o Sway já tinha a ação "power" em action.sh, mas sem atalho.
bindsym $mod+Shift+e exec --no-startup-id $root/scripts/power.sh

# Teclas de mídia (o OSD do SwayOSD é substituído por notificação do dunst)
bindsym XF86AudioRaiseVolume exec --no-startup-id $root/scripts/media.sh volume up
bindsym XF86AudioLowerVolume exec --no-startup-id $root/scripts/media.sh volume down
bindsym XF86AudioMute exec --no-startup-id $root/scripts/media.sh volume mute
bindsym XF86MonBrightnessUp exec --no-startup-id $root/scripts/media.sh brightness up
bindsym XF86MonBrightnessDown exec --no-startup-id $root/scripts/media.sh brightness down

# Manutenção
bindsym $mod+Shift+r reload

# Workspaces (Super+1..9 e Super+Shift+1..9)
bindsym $mod+1 workspace number 1
bindsym $mod+Shift+1 move container to workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+Shift+2 move container to workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+Shift+3 move container to workspace number 3
bindsym $mod+4 workspace number 4
bindsym $mod+Shift+4 move container to workspace number 4
bindsym $mod+5 workspace number 5
bindsym $mod+Shift+5 move container to workspace number 5
bindsym $mod+6 workspace number 6
bindsym $mod+Shift+6 move container to workspace number 6
bindsym $mod+7 workspace number 7
bindsym $mod+Shift+7 move container to workspace number 7
bindsym $mod+8 workspace number 8
bindsym $mod+Shift+8 move container to workspace number 8
bindsym $mod+9 workspace number 9
bindsym $mod+Shift+9 move container to workspace number 9
I3BIND

    write_file "$config_root/i3/config.d/20-session.conf" 0644 <<'I3SESSION'
# Ambiente para ativação de portais e serviços via D-Bus.
exec --no-startup-id dbus-update-activation-environment --systemd DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE

# Fundo sólido: sem wallpaper, sem daemon de papel de parede.
exec --no-startup-id xsetroot -solid '#101315'

# Energia: sem screensaver e sem desligamento automático da tela.
exec --no-startup-id xset s off
exec --no-startup-id xset s noblank
exec --no-startup-id xset -dpms

# Notificações, clipboard, polkit e temperatura de cor.
exec --no-startup-id dunst
exec --no-startup-id clipmenud
exec --no-startup-id /usr/lib/polkit-kde-authentication-agent-1
exec --no-startup-id gammastep

# NÃO bloqueia por inatividade nem ao suspender/hibernar.
# (alguns apps rodam "xset s default" e reativam o screensaver; --ignore-xss
# garante que a inatividade nunca dispare o i3lock)
exec --no-startup-id xss-lock --ignore-xss --ignore-sleep -- i3lock --nofork -c 101315

# Diminui o brilho após 5 minutos e restaura quando há atividade.
exec --no-startup-id $root/scripts/idle.sh
I3SESSION

    write_file "$config_root/i3status/config" 0644 <<'I3STATUS'
# Barra enxuta: sem ícones, sem polling agressivo.
general {
    output_format = "i3bar"
    colors = true
    interval = 10
    color_good = "#a6e3a1"
    color_degraded = "#f9e2af"
    color_bad = "#f38ba8"
}

order += "cpu_usage"
order += "memory"
order += "wireless _first_"
order += "ethernet _first_"
order += "battery all"
# O volume não é mais gerado pelo i3status: o status.sh cria e atualiza
# esse bloco diretamente (via wpctl), para que o scroll mexa só no volume.
order += "tztime local"

cpu_usage {
    format = "CPU %usage"
}

memory {
    format = "RAM %used"
    threshold_degraded = "10%"
    threshold_critical = "5%"
}

wireless _first_ {
    format_up = "W %essid"
    format_down = "W off"
}

ethernet _first_ {
    # Não exibe o IP por privacidade; mostra apenas o estado da conexão.
    format_up = "Conectada"
    format_down = "Desconectada"
}

battery all {
    # Mostra estado, porcentagem e tempo restante. Em desktop sem bateria
    # o bloco fica vazio e o status.sh o remove da barra.
    format = "%status %percentage %remaining"
    format_down = ""
    status_chr = "CHR"
    status_bat = "BAT"
    status_unk = "?"
    status_full = "FULL"
    status_idle = "IDLE"
    path = "/sys/class/power_supply/BAT%d/uevent"
    low_threshold = 20
    threshold_type = percentage
    hide_seconds = true
}

tztime local {
    format = "%a %d/%m %H:%M"
}
I3STATUS

    write_file "$config_root/dunst/dunstrc" 0644 <<'DUNSTRC'
[global]
    font = JetBrainsMono Nerd Font 10
    markup = full
    format = "<b>%s</b>\n%b"
    alignment = left
    vertical_alignment = center
    origin = top-right
    offset = 12x12
    width = 360
    height = 240
    notification_limit = 10
    transparency = 0
    separator_height = 2
    padding = 12
    horizontal_padding = 14
    frame_width = 1
    frame_color = "#a5afb4"
    gap_size = 6
    separator_color = frame
    corner_radius = 0
    background = "#101315"
    foreground = "#d9dbdc"
    history_length = 20
    stack_duplicates = true
    show_indicators = yes
    icon_position = left
    max_icon_size = 48
    browser = /usr/bin/xdg-open

[urgency_low]
    background = "#101315"
    foreground = "#a5afb4"
    frame_color = "#a5afb4"
    timeout = 5

[urgency_normal]
    background = "#101315"
    foreground = "#d9dbdc"
    frame_color = "#a5afb4"
    timeout = 8

[urgency_critical]
    background = "#101315"
    foreground = "#f38ba8"
    frame_color = "#f38ba8"
    timeout = 0
DUNSTRC

    # O gammastep do Sway usa adjustment-method=wayland. No X11 precisa ser randr.
    write_file "$config_root/gammastep/config.ini" 0644 <<'GAMMASTEP'
[general]
temp-day=6500
temp-night=5000
dawn-time=07:00
dusk-time=18:00
location-provider=manual
adjustment-method=randr

[manual]
lat=0
lon=0
GAMMASTEP

    write_file "$config_root/xdg-desktop-portal/i3-portals.conf" 0644 <<'PORTALS'
[preferred]
default=gtk
PORTALS

    write_file "$config_root/i3/scripts/browser.sh" 0755 <<'BROWSER'
#!/usr/bin/env bash
set -euo pipefail
browser=$(xdg-settings get default-web-browser || true)
if [[ -n $browser ]]; then
    exec gtk-launch "$browser"
fi
exec firefox
BROWSER

    write_file "$config_root/i3/scripts/screenshot.sh" 0755 <<'SHOT'
#!/usr/bin/env bash
set -euo pipefail
# Se o slop for cancelado, o maim sai sem imagem e nada é notificado.
if ! maim -s -u | xclip -selection clipboard -t image/png; then
    exit 0
fi
notify-send -a i3 "Captura de tela" "Região copiada para a área de transferência"
SHOT

    write_file "$config_root/i3/scripts/clipboard.sh" 0755 <<'CLIP'
#!/usr/bin/env bash
set -euo pipefail
# O clipmenu usa o rofi como launcher e o clipmenud mantém o histórico.
export CM_LAUNCHER=rofi
exec clipmenu
CLIP

    write_file "$config_root/i3/scripts/power.sh" 0755 <<'POWER'
#!/usr/bin/env bash
set -uo pipefail

log="${XDG_RUNTIME_DIR:-/tmp}/i3-power-menu.log"
exec >>"$log" 2>&1
echo "---- $(date '+%F %T') ----"
echo "DISPLAY=${DISPLAY:-} XDG_SESSION_ID=${XDG_SESSION_ID:-} USER=${USER:-}"

choice=$(printf '%s\n' Bloquear Sair Reiniciar Desligar |
    rofi -dmenu -i -no-custom -p Energia) || { echo "rofi cancelled (exit=$?)"; exit 0; }
echo "choice=$choice"
[[ -n $choice ]] || exit 0

if [[ $choice == Bloquear ]]; then
    echo "locking"
    exec i3lock -c 101315
fi

confirm=$(printf '%s\n' Cancelar Confirmar |
    rofi -dmenu -i -no-custom -p "$choice?") || { echo "confirm cancelled"; exit 0; }
echo "confirm=$confirm"
[[ $confirm == Confirmar ]] || exit 0

case "$choice" in
    Sair)
        # Encerra o i3 de forma limpa; o SDDM detecta o fim da sessão e
        # reabre o greeter. Usar "loginctl terminate-session" aqui mata o
        # sddm-helper à força e deixa a tela preta sem greeter.
        echo "logout (i3-msg exit)"
        if ! i3-msg exit; then
            echo "i3-msg exit falhou; tentando loginctl"
            if [[ -n "${XDG_SESSION_ID:-}" ]]; then
                loginctl terminate-session "$XDG_SESSION_ID"
            fi
        fi
        ;;
    Reiniciar)
        echo "reboot"
        systemctl reboot || loginctl reboot
        ;;
    Desligar)
        echo "poweroff"
        systemctl poweroff || loginctl poweroff
        ;;
    *)
        echo "unknown choice: $choice"
        ;;
esac
POWER

    write_file "$config_root/i3/scripts/media.sh" 0755 <<'MEDIA'
#!/usr/bin/env bash
set -uo pipefail

notify() {
    local title=$1 body=$2 percent=$3
    if command -v dunstify >/dev/null 2>&1; then
        dunstify -a osd -r 271828 -t 900 -u low \
            -h string:x-dunst-stack-tag:osd -h int:value:"$percent" \
            "$title" "$body" 2>/dev/null
    else
        notify-send -a osd -t 900 "$title" "$body" 2>/dev/null || true
    fi
}

case "${1:-}:${2:-}" in
    volume:up) wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ || exit 0 ;;
    volume:down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- || exit 0 ;;
    volume:mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle || exit 0 ;;
    brightness:up) brightnessctl -c backlight set 5%+ || exit 0 ;;
    brightness:down) brightnessctl -c backlight set 5%- || exit 0 ;;
    *) exit 2 ;;
esac

case "${1:-}" in
    volume)
        info=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) || exit 0
        percent=$(awk '{printf "%d", $2 * 100}' <<<"$info")
        if [[ $info == *MUTED* ]]; then
            notify "Volume mudo" "$percent%" "$percent"
        else
            notify "Volume" "$percent%" "$percent"
        fi
        ;;
    brightness)
        current=$(brightnessctl -c backlight get 2>/dev/null) || exit 0
        maximum=$(brightnessctl -c backlight max 2>/dev/null) || exit 0
        ((maximum > 0)) || exit 0
        percent=$((current * 100 / maximum))
        notify "Brilho" "$percent%" "$percent"
        ;;
esac
MEDIA

    write_file "$config_root/i3/scripts/status.sh" 0755 <<'STATUS'
#!/usr/bin/env python3
import glob
import json
import os
import re
import subprocess
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))

POWER_NAME = "power"
POWER_SCRIPT = os.path.join(HERE, "power.sh")
NETWORK_SCRIPT = os.path.join(HERE, "network.sh")
MEDIA_SCRIPT = os.path.join(HERE, "media.sh")

NETWORK_NAMES = ("wireless", "ethernet")


LOG = os.path.expanduser("~/.cache/i3-status-power.log")

# Estado do bloco de volume. O volume NÃO vem do i3status: atualizá-lo por
# lá (SIGUSR1) fazia o i3status recalcular todos os blocos, inclusive a CPU.
_state_lock = threading.Lock()
_write_lock = threading.Lock()
_latest_blocks = None          # último array vindo do i3status (sem o volume)
_volume_state = ("VOL --", None)  # (texto, cor) do bloco de volume


def _log(msg):
    try:
        with open(LOG, "a") as f:
            f.write(msg + "\n")
    except Exception:
        pass


def _spawn_detached(cmd):
    env = os.environ.copy()
    env.setdefault("DISPLAY", ":0")
    subprocess.Popen(
        cmd,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        env=env,
        start_new_session=True,
    )


def _launch_via_i3(script):
    launched = False
    try:
        # Launch via i3 so the program inherits the session environment.
        r = subprocess.run(
            ["i3-msg", "exec", script],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=3,
        )
        _log("i3-msg exec %s rc=%s out=%s err=%s" % (script, r.returncode, (r.stdout or "").strip(), (r.stderr or "").strip()))
        launched = (r.returncode == 0)
    except Exception as e:
        _log("i3-msg failed: %r" % e)
    if not launched:
        try:
            _spawn_detached([script])
            _log("fallback Popen ok: %s" % script)
        except Exception as e2:
            _log("fallback failed: %r" % e2)


def _change_volume(direction):
    try:
        subprocess.run(
            [MEDIA_SCRIPT, "volume", direction],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=3,
        )
        _log("volume %s" % direction)
    except Exception as e:
        _log("volume %s failed: %r" % (direction, e))
    # Atualiza somente o bloco de volume (sem forçar o i3status a
    # recalcular CPU, memória etc.).
    _emit_volume_update()


def _write(text):
    with _write_lock:
        sys.stdout.write(text)
        sys.stdout.flush()


def _read_volume():
    """Lê o volume do sink padrão via wpctl. Devolve (texto, cor)."""
    try:
        r = subprocess.run(
            ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=2,
        )
    except Exception as e:
        _log("wpctl get-volume failed: %r" % e)
        return None
    out = r.stdout or ""
    match = re.search(r"Volume:\s*([0-9]+(?:\.[0-9]+)?)", out)
    if not match:
        return None
    if "MUTED" in out:
        return ("VOL mudo", "#f9e2af")
    pct = int(float(match.group(1)) * 100 + 0.5)
    return ("VOL %d%%" % pct, None)


def _volume_block():
    text, color = _volume_state
    block = {
        "name": "volume",
        "instance": "pulse.Master.0",
        "markup": "none",
        "full_text": text,
    }
    if color:
        block["color"] = color
    return block


def _with_volume(blocks):
    """Insere o bloco de volume antes do relógio (mesma posição de antes)."""
    result = []
    inserted = False
    for block in blocks:
        if isinstance(block, dict) and block.get("name") == "tztime" and not inserted:
            result.append(_volume_block())
            inserted = True
        result.append(block)
    if not inserted:
        result.append(_volume_block())
    return result


def _emit_volume_update(force=False):
    """Reenvia o último array trocando apenas o bloco de volume."""
    global _latest_blocks, _volume_state
    info = _read_volume()
    if info is None:
        return
    with _state_lock:
        if info == _volume_state and not force:
            return
        _volume_state = info
        if _latest_blocks is None:
            return
        _write("," + json.dumps(_with_volume(_latest_blocks), ensure_ascii=False) + "\n")


def _volume_watcher():
    while True:
        _emit_volume_update()
        time.sleep(1)


def handle_clicks():
    # i3bar sends click events on stdin (one JSON object per line, sometimes comma-prefixed).
    _log("handle_clicks started pid=%s" % os.getpid())
    for line in sys.stdin:
        raw = line.rstrip("\n")
        line = raw.strip()
        if not line or line == "[":
            continue
        if line.startswith(","):
            line = line[1:].strip()
        if not line or not line.startswith("{"):
            continue
        try:
            event = json.loads(line)
        except Exception:
            _log("bad json: %r" % raw[:200])
            continue
        _log("event: %s" % event)
        name = event.get("name")
        button = event.get("button")
        if name in NETWORK_NAMES and button == 1:
            _log("network click -> launching")
            _launch_via_i3(NETWORK_SCRIPT)
        elif name == "volume" and button in (4, 5):
            _change_volume("up" if button == 4 else "down")
        elif name == POWER_NAME and button in (1, 2, 3):
            _log("power click -> launching")
            _launch_via_i3(POWER_SCRIPT)


def main():
    global _latest_blocks, _volume_state
    child = subprocess.Popen(
        ["i3status"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        bufsize=1,
    )

    # Estado inicial do volume, para o bloco já aparecer correto na barra.
    info = _read_volume()
    if info is not None:
        _volume_state = info

    threading.Thread(target=handle_clicks, daemon=True).start()
    threading.Thread(target=_volume_watcher, daemon=True).start()

    assert child.stdout is not None
    for raw in child.stdout:
        line = raw.rstrip("\n")
        stripped = line.strip()
        if not stripped:
            continue
        # Header line from i3status: replace/emit with click_events enabled.
        if stripped.startswith("{") and '"version"' in stripped and not stripped.startswith("["):
            try:
                header = json.loads(stripped)
            except Exception:
                header = {"version": 1}
            header["click_events"] = True
            # keep stop_signal/cont_signal if present
            _write(json.dumps(header) + "\n")
            continue
        if stripped == "[":
            _write("[\n")
            continue

        prefix = ""
        payload = stripped
        if payload.startswith(","):
            prefix = ","
            payload = payload[1:]
        if not payload.startswith("["):
            # pass through unknown lines
            _write(line + "\n")
            continue
        try:
            blocks = json.loads(payload)
        except Exception:
            _write(line + "\n")
            continue
        if not isinstance(blocks, list):
            _write(line + "\n")
            continue

        # Bateria: destaca o estado e esconde o bloco quando não há bateria.
        for b in blocks:
            if not isinstance(b, dict) or b.get("name") != "battery":
                continue
            text = (b.get("full_text") or "").strip()
            if not text:
                continue
            if text.startswith("CHR") or text.startswith("FULL"):
                b["color"] = "#a6e3a1"  # carregando / cheia
            else:
                match = re.search(r"(\d+)%", text)
                if match:
                    pct = int(match.group(1))
                    if pct <= 15:
                        b["color"] = "#f38ba8"  # crítica
                    elif pct <= 30:
                        b["color"] = "#f9e2af"  # baixa

        # Avoid duplicating power, hide empty battery blocks (desktop sem
        # bateria) e esconda "W off" quando a máquina não tem placa Wi-Fi.
        has_wireless = bool(glob.glob("/sys/class/net/*/wireless"))

        def _keep_block(b):
            if not isinstance(b, dict):
                return True
            name = b.get("name")
            if name == POWER_NAME:
                return False
            if name == "battery" and not (b.get("full_text") or "").strip():
                return False
            if (
                name == "wireless"
                and not has_wireless
                and (b.get("full_text") or "").strip() == "W off"
            ):
                return False
            return True

        blocks = [b for b in blocks if _keep_block(b)]
        blocks.append({
            "name": POWER_NAME,
            "full_text": "⏻",
            "color": "#f38ba8",
            "separator": True,
            "separator_block_width": 8,
        })
        # Small right padding so status items sit further left from the edge/tray.
        blocks.append({
            "full_text": "",
            "separator": False,
            "separator_block_width": 0,
        })

        # Guarda o array sem o volume; o volume é inserido na hora de emitir
        # (e atualizado depois sem tocar nos demais blocos).
        with _state_lock:
            _latest_blocks = blocks
            out = prefix + json.dumps(_with_volume(blocks), ensure_ascii=False)
            # Escreve ainda sob o lock para não intercalar com uma
            # atualização de volume (evita a barra ficar com volume antigo).
            _write(out + "\n")

    try:
        child.wait(timeout=1)
    except Exception:
        pass


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
STATUS

    write_file "$config_root/i3/scripts/network.sh" 0755 <<'NETWORK'
#!/usr/bin/env bash
# Abre as opções de rede do NetworkManager (chamado ao clicar em
# ethernet/wireless na barra).
set -uo pipefail

log="${XDG_RUNTIME_DIR:-/tmp}/i3-network.log"
exec >>"$log" 2>&1
echo "---- $(date '+%F %T') ----"
echo "DISPLAY=${DISPLAY:-} XDG_SESSION_ID=${XDG_SESSION_ID:-}"

if command -v nm-connection-editor >/dev/null 2>&1; then
    echo "exec nm-connection-editor"
    exec nm-connection-editor
fi

if command -v nmtui >/dev/null 2>&1; then
    echo "exec nmtui no kitty"
    exec kitty --title "Rede" -e nmtui
fi

if command -v nmcli >/dev/null 2>&1; then
    echo "fallback nmcli no kitty"
    exec kitty --title "Rede" -e bash -lc 'nmcli device status; nmcli connection show; exec bash'
fi

echo "nenhuma ferramenta de rede encontrada"
NETWORK

    write_file "$config_root/i3/scripts/idle-brightness.sh" 0755 <<'IDLEBRIGHT'
#!/usr/bin/env bash
# Diminui o brilho do painel interno e restaura o valor anterior.
set -uo pipefail
state="${XDG_RUNTIME_DIR:-/tmp}/rice-i3-brightness"
exec 9>"$state.lock" || exit 1
flock 9 || exit 1

case "${1:-}" in
    dim)
        [[ ! -e $state ]] || exit 0
        current=$(brightnessctl -c backlight get 2>/dev/null) || exit 0
        maximum=$(brightnessctl -c backlight max 2>/dev/null) || exit 0
        [[ $current =~ ^[0-9]+$ && $maximum =~ ^[0-9]+$ ]] || exit 1
        ((current * 5 > maximum)) || exit 0
        printf '%s\n' "$current" >"$state" || exit 1
        if ! brightnessctl -c backlight set 20%; then
            rm -f -- "$state"
            exit 1
        fi
        ;;
    restore)
        [[ -f $state ]] || exit 0
        read -r previous <"$state" || exit 1
        [[ $previous =~ ^[0-9]+$ ]] || exit 1
        brightnessctl -c backlight set "$previous" && rm -f -- "$state"
        ;;
    *) exit 2 ;;
esac
IDLEBRIGHT

    write_file "$config_root/i3/scripts/idle.sh" 0755 <<'IDLE'
#!/usr/bin/env bash
# Diminui o brilho após 5 minutos de inatividade e restaura ao voltar.
# O painel desliga aos 10 minutos via DPMS (configurado no i3).
set -uo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
dim="$here/idle-brightness.sh"

brightnessctl -c backlight get >/dev/null 2>&1 || exit 0

dimmed=0
restore() {
    if ((dimmed)); then
        bash "$dim" restore || true
        dimmed=0
    fi
}
trap 'restore; exit 0' TERM INT

while :; do
    idle=$(xprintidle 2>/dev/null) || exit 0
    if ((idle >= 300000)); then
        if ((!dimmed)); then
            if bash "$dim" dim; then
                dimmed=1
            fi
        fi
    else
        restore
    fi
    sleep 5
done
IDLE
}

# ---------------------------------------------------------------------------
# Sistema (pacotes e Xorg)
# ---------------------------------------------------------------------------

install_packages() {
    info "Instalando pacotes"
    sudo pacman -S --needed --noconfirm -- "${packages[@]}"
}

install_touchpad_config() {
    local target=/etc/X11/xorg.conf.d/30-touchpad.conf
    info "Configurando touchpad no Xorg"
    sudo mkdir -p -- /etc/X11/xorg.conf.d
    if [[ -e $target ]]; then
        sudo cp -a -- "$target" "$target.bak.$stamp"
        printf 'Backup: %s -> %s.bak.%s\n' "$target" "$target" "$stamp"
    fi
    sudo tee "$target" >/dev/null <<'XORGTOUCHPAD'
Section "InputClass"
    Identifier "libinput touchpad"
    MatchIsTouchpad "on"
    MatchDevicePath "/dev/input/event*"
    Driver "libinput"
    Option "Tapping" "on"
    Option "DisableWhileTyping" "on"
EndSection
XORGTOUCHPAD
}

# ---------------------------------------------------------------------------
# Validação
# ---------------------------------------------------------------------------

validate_configs() {
    local script err rc

    for script in "$config_root"/i3/scripts/*.sh; do
        if head -n 1 "$script" | grep -q python; then
            python3 -c 'import sys; compile(open(sys.argv[1]).read(), sys.argv[1], "exec")' "$script" ||
                die "Erro de sintaxe em $script"
        else
            bash -n "$script" || die "Erro de sintaxe em $script"
        fi
    done

    if command -v i3 >/dev/null 2>&1; then
        info "Validando a configuração do i3"
        if ! i3 -C -c "$config_root/i3/config"; then
            die "A configuração do i3 não passou em 'i3 -C'. O backup está em $backup_dir."
        fi
    else
        warn "i3 não está instalado; validação do i3 ignorada."
    fi

    if command -v i3status >/dev/null 2>&1; then
        info "Validando a configuração do i3status"
        err=$(mktemp)
        set +e
        timeout 2 i3status -c "$config_root/i3status/config" >/dev/null 2>"$err"
        rc=$?
        set -e
        if ((rc != 0 && rc != 124)); then
            cat "$err" >&2
            rm -f -- "$err"
            die "A configuração do i3status não validou."
        fi
        rm -f -- "$err"
    else
        warn "i3status não está instalado; validação da barra ignorada."
    fi

    if [[ -n ${DISPLAY:-} ]] && command -v dunst >/dev/null 2>&1 && command -v dbus-run-session >/dev/null 2>&1; then
        info "Validando a configuração do dunst"
        err=$(mktemp)
        set +e
        dbus-run-session -- timeout 2 dunst -config "$config_root/dunst/dunstrc" -print >/dev/null 2>"$err"
        rc=$?
        set -e
        if ((rc != 0 && rc != 124)); then
            warn "O dunst reclamou da configuração (a sessão atual pode estar usando outro daemon):"
            cat "$err" >&2
        fi
        rm -f -- "$err"
    fi
}

# ---------------------------------------------------------------------------
# Execução
# ---------------------------------------------------------------------------

if ((!config_only)); then
    sudo -v || die "Não foi possível autorizar o sudo."
    install_packages
fi

backup_user_configs
write_configs

if ((!config_only)); then
    install_touchpad_config
fi

validate_configs

if ((backup_made)); then
    backup_note="Backups desta execução : $backup_dir"
else
    backup_note="Backups desta execução : nenhum (não havia configurações anteriores)"
fi

if ((config_only)); then
    headline='Configurações do i3 gravadas.'
else
    headline='Sessão i3 instalada. Saia da sessão atual e escolha "i3" no SDDM.'
fi

info "Concluído"
cat <<EOF

$headline

Configuração principal : $config_root/i3/config
Atalhos                : $config_root/i3/config.d/10-bindings.conf
Sessão/autostart       : $config_root/i3/config.d/20-session.conf
Barra                  : $config_root/i3status/config
Notificações           : $config_root/dunst/dunstrc
$backup_note

Atalhos preservados do Sway: Super+Q/W/F, setas, Super+1..9,
Super+Shift+1..9, Super+E, Super+Return, Super+Space,
Super+Shift+Return, Super+L, Super+Shift+S, Super+V, Super+Shift+R e mídia.

Diferenças em relação ao Sway:
  - sem compositor: sem blur, transparência, sombras ou animações;
  - sem wallpaper: fundo sólido definido com xsetroot;
  - Super+Shift+W, Super+period e Super+comma (wallpaper) não existem;
  - Super+Shift+Space (tema) não existe;
  - gestos de três dedos não existem;
  - Super+Shift+E abre o menu de energia (novo atalho).

Para testar a configuração sem trocar de sessão:
  i3 -C -c $config_root/i3/config
EOF

if ((backup_made)); then
    printf '\nSe algo der errado, as configurações anteriores estão em:\n  %s\n' "$backup_dir"
fi

if ((config_only)); then
    printf '\nModo --config-only: pacotes e /etc não foram alterados.\n'
fi
