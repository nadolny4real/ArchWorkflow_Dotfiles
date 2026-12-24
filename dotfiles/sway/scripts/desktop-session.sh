#!/usr/bin/env bash
# Mantém o pcmanfm-qt --desktop rodando e garante salvamento das posições dos ícones.
set -uo pipefail

export QT_QPA_PLATFORMTHEME=qt6ct
shim="$HOME/.local/lib/pcmanfm-savepos.so"
if [ -f "$shim" ]; then
    export LD_PRELOAD="$shim${LD_PRELOAD:+:$LD_PRELOAD}"
fi

sleep 2
child=0
cleanup() {
    trap - EXIT INT TERM
    if [ "$child" -gt 0 ] && kill -0 "$child" 2>/dev/null; then
        # SIGTERM dispara QCoreApplication::quit(); o shim fecha as DesktopWindow
        # antes do quit para gravar desktop-items-<output>.conf.
        kill -TERM "$child" 2>/dev/null || true
        for _ in 1 2 3 4 5; do
            kill -0 "$child" 2>/dev/null || break
            sleep 0.2
        done
    fi
    exit 0
}
trap cleanup EXIT INT TERM

while swaymsg -t get_version >/dev/null 2>&1; do
    pcmanfm-qt --desktop &
    child=$!
    wait "$child" || true
    child=0
    swaymsg -t get_version >/dev/null 2>&1 || break
    sleep 2
done
