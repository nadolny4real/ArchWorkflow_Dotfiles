#!/usr/bin/env bash
set -u

STEP=5
MIN=10
MAX=100
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/waybar-brightness"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/waybar-brightness.lock"

mkdir -p "$(dirname "$CACHE")"

read_cache() {
  [[ -f "$CACHE" ]] && cat "$CACHE"
}

clamp() {
  local val=$1
  (( val < MIN )) && val=$MIN
  (( val > MAX )) && val=$MAX
  echo "$val"
}

get_current() {
  local cached
  cached=$(read_cache)
  if [[ "$cached" =~ ^[0-9]+$ ]]; then
    clamp "$cached"
  else
    echo "100"
  fi
}

print_json() {
  local val=$1
  printf '{"text":"%s%%","tooltip":"Brilho da tela (software): %s%%\\nScroll para ajustar (conforto noturno)","percentage":%s,"class":"brightness"}\n' "$val" "$val" "$val"
}

cmd=${1:-get}
case "$cmd" in
  get)
    print_json "$(get_current)"
    ;;
  up|down|set)
    # trava por no máximo 1s; nunca fica preso
    exec 9>"$LOCK"
    flock -w 1 9 || true
    cur=$(get_current)
    if [[ "$cmd" == "up" ]]; then
      val=$(clamp $((cur + STEP)))
    elif [[ "$cmd" == "down" ]]; then
      val=$(clamp $((cur - STEP)))
    else
      val=$(clamp "${2:-100}")
    fi
    # escrita atômica via tmp + mv
    tmp="$CACHE.tmp.$$"
    echo "$val" > "$tmp"
    mv -f "$tmp" "$CACHE"
    flock -u 9 2>/dev/null || true
    print_json "$val"
    ;;
  *)
    print_json "$(get_current)"
    ;;
esac
