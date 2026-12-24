// Salva as posições dos ícones do pcmanfm-qt --desktop ao encerrar no Wayland.
//
// O pcmanfm-qt só grava desktop-items-<output>.conf em DesktopWindow::closeEvent(),
// mas seu handler de SIGTERM chama apenas QCoreApplication::quit() (sem fechar as
// janelas do desktop). Este shim LD_PRELOAD fecha as DesktopWindow antes do quit,
// disparando closeEvent() e preservando as posições entre reinícios.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <dlfcn.h>

#include <QApplication>
#include <QWidget>

namespace {

void closeDesktopWindows() {
    static bool done = false;
    if (done || !QCoreApplication::instance()) {
        return;
    }
    done = true;
    const auto windows = QApplication::topLevelWidgets();
    for (QWidget* win : windows) {
        if (win && win->inherits("PCManFM::DesktopWindow")) {
            win->close(); // aciona DesktopWindow::closeEvent -> saveItemPositions()
        }
    }
}

using QuitFn = void (*)();
using ExitFn = void (*)(int);

} // namespace

extern "C" void _ZN16QCoreApplication4quitEv() {
    closeDesktopWindows();
    static QuitFn real_quit = reinterpret_cast<QuitFn>(
        dlsym(RTLD_NEXT, "_ZN16QCoreApplication4quitEv"));
    if (real_quit) {
        real_quit();
    }
}

extern "C" void _ZN16QCoreApplication4exitEi(int code) {
    closeDesktopWindows();
    static ExitFn real_exit = reinterpret_cast<ExitFn>(
        dlsym(RTLD_NEXT, "_ZN16QCoreApplication4exitEi"));
    if (real_exit) {
        real_exit(code);
    }
}
