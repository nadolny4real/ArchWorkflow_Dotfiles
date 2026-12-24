#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
export XDG_DATA_HOME="$temp/data" XDG_RUNTIME_DIR="$temp/runtime" XDG_CONFIG_HOME="$temp/config"
export HYPRLAND_INSTANCE_SIGNATURE=test TEST_DIR="$temp" PATH="$temp/bin:$PATH"
pack="$XDG_DATA_HOME/rice-arch/Wallpapers_Pack/wallpapers"
mkdir -p "$pack/nord" "$pack/gruvbox" "$XDG_RUNTIME_DIR" "$temp/bin" "$XDG_CONFIG_HOME"
cp -r dotfiles/. "$XDG_CONFIG_HOME/"
printf 'teste, cenário\n' > "$pack/teste, cenário.png"
printf 'nord-1\n' > "$pack/nord/1.jpg"
printf 'nord-2\n' > "$pack/nord/2.jpg"
printf 'gruvbox-1\n' > "$pack/gruvbox/1.png"
cat > "$temp/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
[[ $1 == hyprpaper && $2 == wallpaper && $3 == ,*,cover ]] || exit 2
[[ ${FAIL_WALLPAPER:-0} == 0 ]] && echo ok || echo erro
MOCK
cat > "$temp/bin/hyprlock" <<'MOCK'
#!/usr/bin/env bash
set -eu
[[ $1 == --config ]]
cp -- "$2" "$TEST_DIR/lock.conf"
image=$(sed -n 's/^    path = //p' "$2")
if [[ -n $image ]]; then cp -- "$image" "$TEST_DIR/lock-image"; fi
MOCK
chmod +x "$temp/bin/"*
runtime="$XDG_RUNTIME_DIR/rice-wallpaper-test"
wallpaper="$XDG_CONFIG_HOME/hypr/scripts/wallpaper.sh"
selected="$XDG_CONFIG_HOME/hypr/wallpaper"

# Sem preferência salva, apply mantém o fundo preto e não fixa nenhuma imagem.
bash "$wallpaper" apply
[[ ! -e $selected ]]
cmp "$(cat "$runtime/current")" "$runtime/black.png"
bash dotfiles/hypr/scripts/lock.sh
grep -q 'path = ' "$temp/lock.conf"
cmp "$runtime/black.png" "$temp/lock-image"

# A navegação manual alcança todas as pastas e fixa a imagem escolhida.
printf 'gruvbox\n' > "$XDG_CONFIG_HOME/hypr/current-theme"
bash "$wallpaper" next
read -r current < "$runtime/current"
cmp "$current" "$pack/gruvbox/1.png"
[[ $(cat "$selected") == "$pack/gruvbox/1.png" ]]
cp "$runtime/current" "$temp/before-failure"
if FAIL_WALLPAPER=1 bash "$wallpaper" next; then exit 1; fi
cmp "$runtime/current" "$temp/before-failure"
[[ $(cat "$selected") == "$pack/gruvbox/1.png" ]]
bash "$wallpaper" next
cmp "$(cat "$runtime/current")" "$pack/nord/1.jpg"
bash "$wallpaper" prev
cmp "$(cat "$runtime/current")" "$pack/gruvbox/1.png"

# Trocar de tema não altera o wallpaper fixo.
cat > "$temp/bin/rofi" <<'MOCK'
#!/usr/bin/env bash
cat >/dev/null
printf 'nord\n'
MOCK
cat > "$temp/bin/pgrep" <<'MOCK'
#!/usr/bin/env bash
exit 1
MOCK
cat > "$XDG_CONFIG_HOME/hypr/scripts/gtk-theme.sh" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
sed -i '/\[\[ $1 == hyprpaper/i [[ $1 == reload ]] && exit 0' "$temp/bin/hyprctl"
chmod +x "$temp/bin/rofi" "$temp/bin/pgrep"
bash "$XDG_CONFIG_HOME/hypr/scripts/theme.sh" menu
cmp "$(cat "$runtime/current")" "$pack/gruvbox/1.png"
[[ $(cat "$selected") == "$pack/gruvbox/1.png" ]]
[[ $(cat "$XDG_CONFIG_HOME/hypr/current-theme") == nord ]]

# O menu lista imagens de todas as pastas e da raiz, e fixa a seleção.
cat > "$temp/bin/rofi" <<'MOCK'
#!/usr/bin/env bash
if [[ $1 == -e ]]; then printf '%s\n' "$2" > "$TEST_DIR/empty-menu"; exit 0; fi
cat > "$TEST_DIR/menu"
[[ ${CANCEL_MENU:-0} == 0 ]] || exit 1
printf '%s\n' "${PICK_INDEX:-0}"
MOCK
chmod +x "$temp/bin/rofi"
mapfile -d '' -t menu_images < <(find "$pack" -type f -print0 | sort -z)
target="$pack/teste, cenário.png"
for index in "${!menu_images[@]}"; do
    if [[ ${menu_images[index]} == "$target" ]]; then break; fi
done
cp "$selected" "$temp/before-cancel"
CANCEL_MENU=1 bash "$wallpaper" menu
cmp "$temp/before-cancel" "$selected"
PICK_INDEX=$index bash "$wallpaper" menu
grep -azq 'icon' "$temp/menu"
grep -aq 'nord/1.jpg' "$temp/menu"
grep -aq 'gruvbox/1.png' "$temp/menu"
grep -aq 'teste, cenário.png' "$temp/menu"
cmp "$(cat "$runtime/current")" "$target"
[[ $(cat "$selected") == "$target" ]]

# No login (apply), a imagem fixa é reaplicada independentemente do tema.
printf 'catppuccin\n' > "$XDG_CONFIG_HOME/hypr/current-theme"
bash "$wallpaper" apply
cmp "$(cat "$runtime/current")" "$target"
[[ $(cat "$selected") == "$target" ]]

# --disable limpa a preferência e aplica o fundo preto.
bash "$wallpaper" --disable
[[ ! -e $selected ]]
cmp "$(cat "$runtime/current")" "$runtime/black.png"

printf '[OK] wallpaper fixo sem limite por tema (Hyprland)\n'
