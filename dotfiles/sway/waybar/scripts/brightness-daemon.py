#!/usr/bin/env python3
"""Daemon de brilho por software via wlr-gamma-control (sem gammastep)."""
import array
import os
import signal
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pywayland.client import Display
from pywayland.protocol.wayland import WlOutput, WlRegistry
from gamma_proto.wlr_gamma_control_unstable_v1 import (
    ZwlrGammaControlManagerV1,
)

CACHE = Path(os.environ.get('XDG_CACHE_HOME', str(Path.home() / '.cache'))) / 'waybar-brightness'
MIN, MAX = 10, 100
POLL = 0.15

def clamp(v):
    return max(MIN, min(MAX, int(v)))

def current():
    try:
        return clamp(CACHE.read_text().strip())
    except Exception:
        return 100

class GammaController:
    def __init__(self):
        self.display = Display(os.environ.get('WAYLAND_DISPLAY') or 'wayland-1')
        self.display.connect()
        registry = self.display.get_registry()
        self.outputs = []
        self.manager = None
        self.gamma_size = None

        def on_global(_proxy, name, iface, version):
            if iface == 'wl_output':
                self.outputs.append(registry.bind(name, WlOutput, version))
            elif iface == 'zwlr_gamma_control_manager_v1':
                self.manager = registry.bind(name, ZwlrGammaControlManagerV1, version)

        registry.dispatcher['global'] = on_global
        self.display.roundtrip()

        if self.manager is None or not self.outputs:
            raise RuntimeError('manager/output indisponível')

        self.controls = []
        self._sizes = []
        self.failed = False
        for output in self.outputs:
            control = self.manager.get_gamma_control(output)
            self._sizes.append([None])
            control.dispatcher['gamma_size'] = lambda proxy, size, slot=self._sizes[-1]: slot.__setitem__(0, size)
            control.dispatcher['failed'] = lambda _proxy: setattr(self, 'failed', True)
            self.controls.append(control)
        self.display.roundtrip()
        self.gamma_size = next((s[0] for s in self._sizes if s[0]), None)
        if not self.gamma_size:
            raise RuntimeError('gamma_size não recebido')

    def apply(self, value):
        factor = value / 100.0
        size = self.gamma_size

        # Usa rampa identica para R, G e B. Segundo o protocolo wlr, cada amostra
        # e uint16_t e as rampas vao concatenadas R | G | B.
        ramp = array.array('H', (max(0, min(0xFFFF, int(i * factor * 0xFFFF / (size - 1)))) for i in range(size)))
        raw = ramp.tobytes() * 3

        fd = os.memfd_create('waybar-gamma', 0)
        os.write(fd, raw)
        os.lseek(fd, 0, os.SEEK_SET)
        for control in self.controls:
            control.set_gamma(fd)
        self.display.flush()
        os.close(fd)

    def close(self):
        for control in self.controls:
            try:
                control.destroy()
            except Exception:
                pass
        self.display.flush()
        self.display.disconnect()

def main():
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    state = {'gc': None}

    def cleanup(*_):
        gc = state['gc']
        if gc is not None:
            try:
                gc.close()
            except Exception:
                pass
        sys.exit(0)

    signal.signal(signal.SIGTERM, cleanup)
    signal.signal(signal.SIGINT, cleanup)

    last = None
    while True:
        gc = state['gc']
        try:
            if gc is None or gc.failed:
                if gc is not None:
                    gc.close()
                    state['gc'] = None
                gc = GammaController()
                state['gc'] = gc
                last = None
                print('brightness-daemon: gamma control adquirido', file=sys.stderr, flush=True)
            val = current()
            if val != last:
                gc.apply(val)
                last = val
            gc.display.flush()
            gc.display.dispatch()
        except Exception as exc:
            print(f'brightness-daemon: {exc}; reconectando', file=sys.stderr, flush=True)
            if gc is not None:
                try:
                    gc.close()
                except Exception:
                    pass
            state['gc'] = None
            last = None
            time.sleep(1)
        time.sleep(POLL)

if __name__ == '__main__':
    main()
