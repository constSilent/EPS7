# --- standard library ---
from pathlib import Path
import os
import sys

# --- third-party (PySide6) ---
from PySide6.QtCore import QObject, Signal, Slot, QUrl
from PySide6.QtGui import QAction, QIcon          # QAction poprawnie z QtGui
from PySide6.QtMultimedia import QSoundEffect     # dźwięk WAV
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon, QStyle

# --- local ---
import config_store as cfg
import geometry_store as geo
import server_bridge as bridge
from settings_bridge import SettingsBridge
from alert_bridge import AlertBridge

print(f"[DB] using database at: {geo.DB_PATH}")


# Wyłącz debugowanie QML w konsoli / !!!!warnings!!! JEZELI SĄ BŁĘDY,wywala aplikacjei niewiadomo WHYYYY to TRZEBA ZAHAŁASZCZYĆĆ :D TĄ LINIJKE
os.environ["QT_LOGGING_RULES"] = "default.warning=false"



# Styl Material (żeby custom background/contentItem działał)
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Material")

# DLL-e Qt (Windows Store Python fix)
def _patch_qt_dll_dirs():
    try:
        import PySide6
        qt_dir = Path(PySide6.__file__).resolve().parent
        for p in [qt_dir, qt_dir / "plugins", qt_dir / "qml", qt_dir / "bin"]:
            if p.exists():
                try:
                    os.add_dll_directory(str(p))
                except Exception:
                    pass
        os.environ.setdefault("QT_PLUGIN_PATH", str(qt_dir / "plugins"))
        os.environ.setdefault("QML2_IMPORT_PATH", str(qt_dir / "qml"))
    except Exception as e:
        print("UWAGA: nie udało się skonfigurować ścieżek Qt:", e, flush=True)

_patch_qt_dll_dirs()


def _resource_path(rel: str) -> Path:
    """Ścieżka do zasobu (działa też w EXE, np. PyInstaller)."""
    base = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
    return (base / rel).resolve()

def _find_sound_file() -> Path | None:
    """Szuka sounds/ping.wav obok main.py; parę bezpiecznych lokalizacji."""
    candidates = [
        Path(__file__).resolve().parent / "sounds" / "ping.wav",
        Path.cwd() / "sounds" / "ping.wav",
        _resource_path("sounds/ping.wav"),
    ]
    for c in candidates:
        if c.exists():
            return c
    return None

class Controller(QObject):
    # sygnały do QML
    pingReceived = Signal(str, str, str)  # from, message, id
    heartbeat = Signal()
    mumbleLinksChanged = Signal(str, 'QVariant')  # server, list                  # keep-alive od pluginu

    def __init__(self):
        super().__init__()
        self._server = None
        self._tray: QSystemTrayIcon | None = None

        # === DŹWIĘK ===
        self._ding = QSoundEffect()
        self._ding.setLoopCount(1)
        self._ding.setVolume(0.7)  # 0.0–1.0
        self._sound_ok = False
        # Wczytaj ustawienia startowe
        try:
            v = float(cfg.get('sound_volume', '0.7'))
            self._ding.setVolume(v)
        except Exception:
            pass
        se = cfg.get('sound_enabled', '1')
        self._sound_ok = str(se).lower() in ('1','true','yes','on')


        wav = _find_sound_file()
        if wav:
            try:
                self._ding.setSource(QUrl.fromLocalFile(str(wav)))
                self._sound_ok = True
                print(f"[AUDIO] Using WAV: {wav}", flush=True)
            except Exception as e:
                print(f"[AUDIO] Failed to set WAV source: {e}", flush=True)
        else:
            print("[AUDIO] sounds/ping.wav not found — using system beep fallback.", flush=True)

        # lokalne podpięcia (audio + powiadomienia)
        self.pingReceived.connect(self._on_ping)
        self.heartbeat.connect(self._on_heartbeat)

    # Geometria (SQLite)
    @Slot(str, result="QVariant")
    def loadWindowState(self, name: str):
        return geo.load(name) or {}

    @Slot(str, float, float, float, float)
    def saveWindowState(self, name: str, x: float, y: float, w: float, h: float):
        geo.save(name, x, y, w, h)

    def set_tray(self, tray: QSystemTrayIcon):
        self._tray = tray

    # ===== ZDARZENIA =====
    def _play_sound(self):
        try:
            if self._sound_ok:
                self._ding.play()
            else:
                QApplication.beep()
        except Exception as e:
            print(f"[AUDIO] Play error, fallback beep. Reason: {e}", flush=True)
            QApplication.beep()

    def _on_ping(self, frm: str, message: str, mid: str):
        self._play_sound()
        # balonik w trayu (jeśli ikona jest widoczna)
        if self._tray and self._tray.isVisible():
            title = f"Ping: {frm or 'EVE'}"
            body = (message or "").strip()
            if len(body) > 180:
                body = body[:180] + "…"
            try:
                self._tray.showMessage(title, body or "Nowy ping", QSystemTrayIcon.Information, 4000)
            except Exception:
                pass

    def _on_heartbeat(self):
        if self._tray:
            self._tray.setToolTip("Plugin: Online")

    @Slot(float)
    def setVolume(self, vol: float):
        try:
            vol = max(0.0, min(1.0, float(vol)))
        except Exception:
            vol = 0.7
        self._ding.setVolume(vol)

    @Slot(bool)
    def setSoundEnabled(self, enabled: bool):
        self._sound_ok = bool(enabled)

    @Slot()
    def quit(self):
        try:
            if self._server:
                print("[INFO] Shutting down HTTP bridge…", flush=True)
                self._server.shutdown()
        except Exception:
            pass
        QApplication.quit()

def _create_tray(app: QApplication, controller: Controller, root_window):
    tray = QSystemTrayIcon()
    icon = app.style().standardIcon(QStyle.SP_MessageBoxInformation)
    tray.setIcon(icon)
    tray.setToolTip("Plugin: Offline")

    menu = QMenu()
    act_show = QAction("Pokaż okno")
    act_hide = QAction("Ukryj okno")
    act_quit = QAction("Zamknij")

    act_show.triggered.connect(lambda: (root_window.showNormal(), root_window.raise_(), root_window.requestActivate()))
    act_hide.triggered.connect(lambda: root_window.hide())
    act_quit.triggered.connect(controller.quit)

    menu.addAction(act_show)
    menu.addAction(act_hide)
    menu.addSeparator()
    menu.addAction(act_quit)
    tray.setContextMenu(menu)

    # podwójny klik w ikonę — pokaż/ukryj
    def _activated(reason):
        if reason == QSystemTrayIcon.DoubleClick:
            if root_window.isVisible():
                root_window.hide()
            else:
                root_window.showNormal()
                root_window.raise_()
                root_window.requestActivate()
    tray.activated.connect(_activated)

    tray.show()
    controller.set_tray(tray)
    return tray

def run():
    app = QApplication(sys.argv)
    app.setWindowIcon(QIcon(str(Path(__file__).resolve().parent / "images" / "eps.ico")))
    engine = QQmlApplicationEngine()

    controller = Controller()
    engine.rootContext().setContextProperty("controller", controller)
    settings = SettingsBridge(controller)
    engine.rootContext().setContextProperty("settings", settings)
    alert_bridge = AlertBridge()
    engine.rootContext().setContextProperty("AlertBridge", alert_bridge)
    engine.rootContext().setContextProperty("alert_bridge", alert_bridge)

    # Start serwera HTTP (odbiera heartbeat/ping z pluginu)
    httpd, thread = bridge.start_server(controller, host="127.0.0.1", port=5000)
    controller._server = httpd
    print(f"[INFO] Server thread alive: {thread.is_alive()}", flush=True)

    qml_path = Path(__file__).with_name("main.qml")
    engine.load(str(qml_path))
    if not engine.rootObjects():
        sys.exit(-1)

    # Główny obiekt QML (ApplicationWindow)
    root_window = engine.rootObjects()[0]

    # Ikona w trayu
    _create_tray(app, controller, root_window)

    sys.exit(app.exec())

if __name__ == "__main__":
    run()
