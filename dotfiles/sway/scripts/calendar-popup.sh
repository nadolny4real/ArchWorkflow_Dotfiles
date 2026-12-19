#!/usr/bin/env bash
set -euo pipefail

# Abre o GNOME Calendar como app.
if command -v gnome-calendar >/dev/null 2>&1; then
  gnome-calendar >/dev/null 2>&1 &
else
  flatpak run org.gnome.Calendar >/dev/null 2>&1 &
fi

# Garante que abra como janela flutuante (popup centralizado).
for _ in $(seq 1 40); do
  if swaymsg '[app_id="org.gnome.Calendar"] floating enable, resize set width 75 ppt height 78 ppt, move position center' >/dev/null 2>&1; then
    # foca a janela se existir
    swaymsg '[app_id="org.gnome.Calendar"] focus' >/dev/null 2>&1 || true
    exit 0
  fi
  sleep 0.25
done
