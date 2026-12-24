#!/usr/bin/env bash
set -u

STEP=5
MIN=10
MAX=100
VCP=10
DDC_OPTS=(--sleep-multiplier .1)

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}"
CACHE="$CACHE_DIR/waybar-brightness"          # gamma por software (fallback)
DDC_CACHE="$CACHE_DIR/waybar-ddc-brightness"  # último valor conhecido do monitor
MODE_CACHE="$CACHE_DIR/waybar-brightness-mode"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/waybar-brightness.lock"

mkdir -p "$CACHE_DIR"

with_lock() {
  exec 9>"$LOCK"
  flock -w 3 9 || true
  "$@"
  local rc=$?
  flock -u 9 2>/dev/null || true
  return "$rc"
}

clamp() {
  local val=$1
  (( val < MIN )) && val=$MIN
  (( val > MAX )) && val=$MAX
  echo "$val"
}

read_cache() {
  [[ -f "$1" ]] && cat "$1"
}

write_cache() {
  local tmp="$1.tmp.$$"
  echo "$2" > "$tmp"
  mv -f "$tmp" "$1"
}

ddc_read() {
  command -v ddcutil >/dev/null 2>&1 || return 1
  ddcutil "${DDC_OPTS[@]}" getvcp "$VCP" 2>/dev/null \
    | sed -n 's/.*current value = *\([0-9][0-9]*\).*/\1/p' \
    | head -n1
}

ddc_write() {
  local val=$1 attempt actual
  command -v ddcutil >/dev/null 2>&1 || return 1
  for attempt in 1 2; do
    with_lock ddcutil "${DDC_OPTS[@]}" setvcp "$VCP" "$val" >/dev/null 2>&1 || continue
    actual=$(ddc_read)
    if [[ "$actual" =~ ^[0-9]+$ ]] && (( actual >= val - 2 && actual <= val + 2 )); then
      return 0
    fi
  done
  return 1
}

refresh_waybar() {
  pkill -RTMIN+8 waybar 2>/dev/null || true
}

show_osd() {
  command -v swayosd-client >/dev/null 2>&1 || return 0
  swayosd-client --custom-icon display-brightness-symbolic \
    --custom-message "Brilho: $1%" >/dev/null 2>&1 || true
}

# Imprime "<valor> <modo>", sendo modo "ddc" (backlight do monitor) ou "gamma".
current_value() {
  local val
  val=$(ddc_read)
  if [[ "$val" =~ ^[0-9]+$ ]]; then
    val=$(clamp "$val")
    write_cache "$DDC_CACHE" "$val"
    write_cache "$CACHE" 100
    write_cache "$MODE_CACHE" ddc
    echo "$val ddc"
    return
  fi

  if [[ "$(read_cache "$MODE_CACHE")" == "ddc" && "$(read_cache "$DDC_CACHE")" =~ ^[0-9]+$ ]]; then
    write_cache "$CACHE" 100
    echo "$(clamp "$(read_cache "$DDC_CACHE")") ddc"
    return
  fi

  val=$(read_cache "$CACHE")
  [[ "$val" =~ ^[0-9]+$ ]] || val=100
  write_cache "$MODE_CACHE" gamma
  echo "$(clamp "$val") gamma"
}

print_json() {
  local val=$1 mode=$2 tooltip="Brilho da tela (software): $1%"
  [[ "$mode" == "ddc" ]] && tooltip="Brilho do monitor: $1%"
  printf '{"text":"%s%%","tooltip":"%s\\nClique alterna níveis, scroll ajusta","percentage":%s,"class":"brightness"}\n' \
    "$val" "$tooltip" "$val"
}

apply_value() {
  local val=$1 mode=$2 osd=$3
  val=$(clamp "$val")
  if [[ "$mode" == "ddc" ]] && ddc_write "$val"; then
    write_cache "$DDC_CACHE" "$val"
    write_cache "$CACHE" 100
    write_cache "$MODE_CACHE" ddc
  else
    # Sem DDC/CI: o daemon aplica o valor via wlr-gamma-control.
    write_cache "$CACHE" "$val"
    write_cache "$MODE_CACHE" gamma
  fi
  refresh_waybar
  [[ "$osd" == "1" ]] && show_osd "$val"
}

cmd=${1:-get}
osd=0
[[ "${2:-}" == "--osd" ]] && osd=1

read -r val mode < <(current_value)

case "$cmd" in
  up|down|set)
    case "$cmd" in
      up)   new=$((val + STEP)) ;;
      down) new=$((val - STEP)) ;;
      set)  new=${2:-$val} ;;
    esac
    apply_value "$new" "$mode" "$osd"
    read -r val mode < <(current_value)
    print_json "$val" "$mode"
    ;;
  cycle)
    # 100 -> 70 -> 40 -> 15 -> 100, sem deixar o brilho preso no máximo.
    if (( val > 70 )); then
      new=70
    elif (( val > 40 )); then
      new=40
    elif (( val > 15 )); then
      new=15
    else
      new=100
    fi
    apply_value "$new" "$mode" "$osd"
    read -r val mode < <(current_value)
    print_json "$val" "$mode"
    ;;
  *)
    print_json "$val" "$mode"
    ;;
esac
