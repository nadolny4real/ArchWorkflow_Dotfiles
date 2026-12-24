#!/usr/bin/env bash
# Confiança dos atalhos da Área de trabalho + shim que preserva posições dos ícones.
set -uo pipefail

desktop="${XDG_DESKTOP_DIR:-$HOME/Área de trabalho}"
if [ -d "$desktop" ]; then
    for f in "$desktop"/*.desktop; do
        [ -f "$f" ] || continue
        chmod +x "$f"
        gio set -t string "$f" metadata::trust true 2>/dev/null || true
        gio set -t string "$f" metadata::trusted true 2>/dev/null || true
    done
fi

shim="$HOME/.local/lib/pcmanfm-savepos.so"
src="${RICE_REPO:-$HOME/ArchHypr_Dotfiles}/tools/pcmanfm-savepos.c"
if command -v g++ >/dev/null 2>&1 && pkg-config --exists Qt6Widgets && [ -f "$src" ]; then
    mkdir -p "$(dirname "$shim")"
    if [ ! -f "$shim" ] || [ "$src" -nt "$shim" ]; then
        g++ -shared -fPIC -O2 -o "$shim" "$src" $(pkg-config --cflags --libs Qt6Widgets Qt6Core) -ldl
    fi
fi
