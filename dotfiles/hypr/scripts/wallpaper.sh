#!/usr/bin/env bash
set -euo pipefail
config=${XDG_CONFIG_HOME:-$HOME/.config}/hypr
pack=${XDG_DATA_HOME:-$HOME/.local/share}/rice-arch/Wallpapers_Pack/wallpapers
runtime=${XDG_RUNTIME_DIR:?}/rice-wallpaper-${HYPRLAND_INSTANCE_SIGNATURE:?}
selected="$config/wallpaper"
mkdir -p -m 700 -- "$runtime"

list_images() {
  find "$pack" -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print0 |
    sort -z
}

black_image() {
  # PNG preto de 1 × 1, ampliado pelo Hyprpaper.
  printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGAAAAAEAAH2FzhVAAAAAElFTkSuQmCC' |
    base64 -d > "$runtime/black.png"
}

choose_wallpaper() {
  local image label picked
  local -a choices=()
  [[ -d $pack ]] || { printf 'Pasta de wallpapers ausente: %s\n' "$pack" >&2; return 1; }
  mapfile -d '' -t choices < <(list_images)
  if ((${#choices[@]} == 0)); then
    rofi -e "Nenhum wallpaper em $pack."
    return
  fi
  if ! picked=$(
    for image in "${choices[@]}"; do
      label=${image#"$pack"/}
      label=${label//[[:cntrl:]]/ }
      if [[ $image == *$'\n'* || $image == *$'\x1f'* ]]; then
        printf '%s\n' "$label"
      else
        printf '%s\0icon\x1f%s\n' "$label" "$image"
      fi
    done | rofi -dmenu -i -no-custom -show-icons -format i -p Wallpaper \
      -theme-str 'element-icon { size: 96px; } listview { lines: 5; }'
  ); then
    return 0
  fi
  [[ $picked =~ ^[0-9]+$ && $picked -lt ${#choices[@]} ]] || return 1
  set_wallpaper select "${choices[picked]}"
}

apply_image() (
  local image=$1 previous='' candidate reply active attempt
  if [[ -f $runtime/current ]]; then read -r previous <"$runtime/current"; fi
  candidate=$(mktemp --suffix=".${image##*.}" "$runtime/image.XXXXXXXX") || return 1
  trap 'rm -f -- "$candidate" "$runtime/next"' EXIT
  cp -- "$image" "$candidate" || return 1
  # O protocolo usa vírgulas. Envie o caminho temporário em vez do nome do repo.
  reply=$(hyprctl hyprpaper wallpaper ",$candidate,cover") || return 1
  # Algumas versões respondem sem texto mesmo após aplicar a imagem.
  if [[ $reply != ok ]]; then
    for attempt in {1..10}; do
      active=$(hyprctl hyprpaper listactive) || return 1
      if cut -d ' ' -f2- <<<"$active" | grep -Fx -- "$candidate" >/dev/null; then
        break
      fi
      sleep 0.1
    done
    if ! cut -d ' ' -f2- <<<"$active" | grep -Fx -- "$candidate" >/dev/null; then
      printf 'Hyprpaper não confirmou a troca: %s\n' "$reply" >&2
      return 1
    fi
  fi
  # A imagem já está em uso. Preserve-a mesmo se uma escrita de estado falhar.
  trap - EXIT
  printf '%s\n' "$candidate" >"$runtime/next" || return 1
  mv -fT -- "$runtime/next" "$runtime/current" || return 1
  if [[ $previous == "$runtime"/image.* ]]; then rm -f -- "$previous"; fi
)

set_wallpaper() (
  local operation=${1:-apply} selection=${2:-}
  local current='' image
  local -a images=()
  exec 8>"$runtime/update.lock"
  flock 8 || return 1

  if [[ $operation == disable ]]; then
    black_image
    apply_image "$runtime/black.png" || return 1
    rm -f -- "$selected"
    return
  fi
  [[ -d $pack ]] || { printf 'Pasta de wallpapers ausente: %s\n' "$pack" >&2; return 1; }
  mapfile -d '' -t images < <(list_images)
  if [[ $operation == apply ]]; then
    if [[ -f $selected ]]; then read -r current <"$selected" || current=''; fi
    local attempt
    # Espere brevemente pelo IPC do Hyprpaper no início da sessão.
    for attempt in {1..10}; do
      if [[ $current == "$pack"/* && -f $current ]]; then
        apply_image "$current" && return 0
      else
        black_image
        apply_image "$runtime/black.png" && return 0
      fi
      sleep 0.5
    done
    return 1
  fi
  ((${#images[@]} > 0)) || { printf 'Nenhuma imagem encontrada em %s.\n' "$pack" >&2; return 1; }
  if [[ $operation == select ]]; then
    [[ $selection == "$pack"/* ]] || return 1
    local found=0 candidate
    for candidate in "${images[@]}"; do
      if [[ $candidate == "$selection" ]]; then found=1; break; fi
    done
    ((found)) || return 1
    image=$selection
  else
    if [[ -f $selected ]]; then read -r current <"$selected" || current=''; fi
    local cursor=-1 index
    for index in "${!images[@]}"; do
      if [[ ${images[index]} == "$current" ]]; then
        cursor=$index
        break
      fi
    done
    if [[ $operation == prev ]]; then
      if ((cursor < 0)); then cursor=0; else cursor=$(((cursor + ${#images[@]} - 1) % ${#images[@]})); fi
    else
      cursor=$(((cursor + 1) % ${#images[@]}))
    fi
    image=${images[cursor]}
  fi
  apply_image "$image" || return 1
  printf '%s\n' "$image" >"$selected.next" || return 1
  mv -fT -- "$selected.next" "$selected" || return 1
)

case "${1:-}" in
  apply) set_wallpaper apply ;;
  --disable) set_wallpaper disable ;;
  menu) choose_wallpaper ;;
  next | once) set_wallpaper next ;;
  prev) set_wallpaper prev ;;
  *) printf 'Uso: %s {--disable|menu|next|prev|once|apply}\n' "$0" >&2; exit 2 ;;
esac
