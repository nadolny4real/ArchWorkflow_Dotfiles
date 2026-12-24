#!/usr/bin/env python3
"""Wallpaper fixo escolhido em todo o pacote, sem rotação automática."""
import fcntl
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "sway"
PACK = Path(os.environ.get("XDG_DATA_HOME", str(Path.home() / ".local/share"))) / "rice-arch/Wallpapers_Pack/wallpapers"
RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"]) / f"rice-sway-{os.environ['WAYLAND_DISPLAY']}"
RUNTIME.mkdir(mode=0o700, exist_ok=True)
STATE = ROOT / "wallpaper"
EXTENSIONS = (".png", ".jpg", ".jpeg", ".webp")


def command(text):
    responses = json.loads(subprocess.check_output(["swaymsg", "-r", text]))
    if not all(item.get("success") for item in responses):
        raise RuntimeError(str(responses))


def pcmanfm_desktop_running():
    return subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "pcmanfm-qt"],
                          capture_output=True).returncode == 0


def pcmanfm_desktop_managed():
    # Managed when pcmanfm-qt desktop is running, or when user desktop config exists
    # (avoids boot race with swaybg).
    if pcmanfm_desktop_running():
        return True
    conf = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "pcmanfm-qt/desktop.conf"
    return conf.exists() and shutil.which("pcmanfm-qt") is not None


def set_bg_solid(color):
    # Avoid spawning swaybg when pcmanfm-qt desktop is managing the desktop.
    # Do not overwrite pcmanfm's own wallpaper config; just prevent swaybg conflict.
    if pcmanfm_desktop_managed():
        subprocess.run(["killall", "swaybg"], capture_output=True)
        return
    command(f"output * bg {color} solid_color")


def set_bg_image(path):
    if pcmanfm_desktop_managed():
        subprocess.run(["killall", "swaybg"], capture_output=True)
        conf = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "pcmanfm-qt/desktop.conf"
        conf.parent.mkdir(parents=True, exist_ok=True)
        if conf.exists():
            txt = conf.read_text()
        else:
            txt = "[Desktop]\nDesktopFolder=" + str(Path.home() / "Área de trabalho") + "\n"
        import re as _re
        if "WallpaperMode=" in txt:
            txt = _re.sub(r"WallpaperMode=.*", "WallpaperMode=fit", txt)
        else:
            txt += "WallpaperMode=fit\n"
        if "Wallpaper=" in txt:
            txt = _re.sub(r"Wallpaper=.*", f"Wallpaper={path}", txt)
        else:
            txt += f"Wallpaper={path}\n"
        conf.write_text(txt)
        # Apply to running instance (best-effort); config is source of truth.
        subprocess.run(["pcmanfm-qt", "--set-wallpaper", path, "--wallpaper-mode=fit"], capture_output=True)
        return
    command(f"output * bg {json.dumps(path)} fill")


def all_images():
    return sorted(
        str(path)
        for path in PACK.rglob("*")
        if path.is_file() and path.suffix.lower() in EXTENSIONS
    )


def saved_wallpaper():
    return STATE.read_text().strip() if STATE.is_file() else None


def save(path):
    temporary = STATE.with_name(STATE.name + ".next")
    temporary.write_text(path + "\n")
    temporary.replace(STATE)


def change(action, selected=None):
    with (RUNTIME / "wallpapers.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if action == "--disable":
            set_bg_solid("#000000")
            STATE.unlink(missing_ok=True)
            return
        images = all_images()
        if action == "apply":
            target = saved_wallpaper()
            if target not in images:
                target = None
            if target is None:
                set_bg_solid("#000000")
            else:
                set_bg_image(target)
            return
        if not images:
            subprocess.run(["notify-send", "Wallpapers", f"Nenhuma imagem em {PACK}"])
            return
        if selected is not None:
            if selected not in images:
                raise ValueError("O wallpaper selecionado não está mais disponível")
            index = images.index(selected)
        else:
            current = saved_wallpaper()
            cursor = images.index(current) if current in images else -1
            if action == "prev":
                index = (max(0, cursor) - 1) % len(images)
            else:
                index = (cursor + 1) % len(images)
        # Um caminho enviado por IPC é escapado como string JSON.
        set_bg_image(images[index])
        save(images[index])


def menu():
    images = all_images()
    if not images:
        subprocess.run(["notify-send", "Wallpapers", f"Nenhuma imagem em {PACK}"])
        return
    rows = []
    for path in images:
        label = str(Path(path).relative_to(PACK))
        label = "".join(" " if ord(c) < 32 else c for c in label)
        icon = f"\0icon\x1f{path}" if "\n" not in path and "\x1f" not in path else ""
        rows.append(label + icon + "\n")
    result = subprocess.run(["rofi", "-config", str(ROOT / "rofi/config.rasi"), "-dmenu",
                             "-i", "-no-custom", "-show-icons", "-format", "i", "-p", "Wallpaper",
                             "-theme-str", "element-icon { size: 96px; } listview { lines: 5; }"],
                            input="".join(rows), capture_output=True, text=True)
    if result.returncode:
        return
    change("select", images[int(result.stdout.strip())])


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "menu"
    if action == "menu":
        menu()
    elif action in ("next", "prev", "apply", "--disable"):
        change(action)
    else:
        sys.exit("Uso: wallpaper.py [menu|next|prev|apply|--disable]")


if __name__ == "__main__":
    main()
