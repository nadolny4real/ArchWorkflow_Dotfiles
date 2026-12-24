"""Testa o wallpaper fixo do Sway com swaymsg, pcmanfm-qt e rofi simulados."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "dotfiles/sway/scripts/wallpaper.py"


def mock(path, body):
    path.write_text("#!/usr/bin/env bash\n" + body)
    path.chmod(0o755)


with tempfile.TemporaryDirectory() as temporary:
    base = Path(temporary)
    config = base / "config"
    data = base / "data"
    runtime = base / "runtime"
    bindir = base / "bin"
    pack = data / "rice-arch/Wallpapers_Pack/wallpapers"
    for directory in (config / "pcmanfm-qt", config / "sway", runtime, bindir,
                      pack / "nord", pack / "gruvbox", pack / "catppuccin"):
        directory.mkdir(parents=True)
    (config / "sway/current-theme").write_text("gruvbox\n")
    images = [pack / "raiz, cena.png", pack / "nord/1.jpg", pack / "gruvbox/1.png",
              pack / "catppuccin/2.webp"]
    for image in images:
        image.write_text("imagem simulada")
    (pack / "nord/ignorado.txt").write_text("não é imagem")

    env = {
        **os.environ,
        "HOME": str(base),
        "XDG_CONFIG_HOME": str(config),
        "XDG_DATA_HOME": str(data),
        "XDG_RUNTIME_DIR": str(runtime),
        "WAYLAND_DISPLAY": "wayland-test",
        "PATH": f"{bindir}:{os.environ['PATH']}",
        "TEST_DIR": str(base),
    }
    mock(bindir / "swaymsg", 'printf "%s\\n" "$*" >> "$TEST_DIR/sway.log"\nprintf \'[{"success": true}]\\n\'')
    mock(bindir / "pcmanfm-qt", 'printf "%s\\n" "$*" >> "$TEST_DIR/pcmanfm.log"')
    mock(bindir / "pgrep", "exit 1")
    mock(bindir / "killall", "exit 0")
    mock(bindir / "notify-send", 'printf "%s\\n" "$*" >> "$TEST_DIR/notify.log"')
    mock(bindir / "rofi", '''if [[ $1 == -e ]]; then printf '%s\\n' "$2" > "$TEST_DIR/empty"; exit 0; fi
cat > "$TEST_DIR/menu"
[[ ${CANCEL_MENU:-0} == 0 ]] || exit 1
printf '%s\\n' "${PICK_INDEX:-0}"''')

    def run(*args, extra=None):
        return subprocess.run([sys.executable, str(SCRIPT), *args],
                              env={**env, **(extra or {})}, capture_output=True, text=True)

    def bg():
        return (base / "sway.log").read_text().splitlines()[-1].removeprefix("-r ")

    state = config / "sway/wallpaper"
    result = run("apply")
    assert result.returncode == 0, result.stderr
    assert not state.exists()
    assert bg() == 'output * bg #000000 solid_color'

    result = run("next")
    assert result.returncode == 0, result.stderr
    order = sorted(str(p) for p in images)
    assert state.read_text().strip() == order[0]
    assert order[0] in bg()

    # Avança e retrocede pela lista completa, sem filtrar pelo tema ativo.
    result = run("next")
    assert result.returncode == 0, result.stderr
    assert state.read_text().strip() == order[1]
    result = run("prev")
    assert result.returncode == 0, result.stderr
    assert state.read_text().strip() == order[0]

    # Menu mostra imagens de todas as pastas e da raiz; cancelar preserva a escolha.
    before = state.read_text()
    result = run("menu", extra={"CANCEL_MENU": "1"})
    assert result.returncode == 0, result.stderr
    assert state.read_text() == before
    menu = (base / "menu").read_text()
    for label in ("raiz, cena.png", "nord/1.jpg", "gruvbox/1.png", "catppuccin/2.webp"):
        assert label in menu
    assert f"\0icon\x1f{order[0]}" in menu
    assert "ignorado.txt" not in menu
    chosen = order.index(str(pack / "gruvbox/1.png"))
    result = run("menu", extra={"PICK_INDEX": str(chosen)})
    assert result.returncode == 0, result.stderr
    assert state.read_text().strip() == str(pack / "gruvbox/1.png")

    # Login reaplica o wallpaper fixo mesmo depois de trocar o tema.
    (config / "sway/current-theme").write_text("nord\n")
    (base / "sway.log").write_text("")
    result = run("apply")
    assert result.returncode == 0, result.stderr
    assert json.dumps(str(pack / "gruvbox/1.png")) in bg()

    # Se o arquivo salvo desaparecer, volta ao fundo preto sem quebrar.
    (pack / "gruvbox/1.png").unlink()
    result = run("apply")
    assert result.returncode == 0, result.stderr
    assert bg() == 'output * bg #000000 solid_color'

    result = run("next")
    assert result.returncode == 0, result.stderr
    result = run("--disable")
    assert result.returncode == 0, result.stderr
    assert not state.exists()
    assert bg() == 'output * bg #000000 solid_color'

    result = run("loop")
    assert result.returncode != 0
    assert "loop" not in (ROOT / "dotfiles/sway/scripts/start-session.sh").read_text()

print("[OK] wallpaper fixo sem limite por tema (Sway)")
