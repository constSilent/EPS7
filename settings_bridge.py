# settings_bridge.py
from PySide6.QtCore import QObject, Slot, Signal
from pathlib import Path
try:
    from PySide6.QtQml import QJSValue
except Exception:
    class QJSValue:  # fallback gdyby import był niedostępny
        pass

import links_store as links
import config_store as cfg
import geometry_store as geo

def _js_to_py_list(val):
    """
    Konwersja QML/QJSValue (List<object>) -> list[dict].
    Zwraca [] gdy nie można sparsować.
    """
    try:
        if isinstance(val, QJSValue):
            try:
                v = val.toVariant()  # często już pythonowa lista
            except Exception:
                v = None
        else:
            v = val
        if isinstance(v, list):
            out = []
            for e in v:
                if isinstance(e, dict):
                    out.append({"name": (e.get("name") or ""), "url": (e.get("url") or "")})
                else:
                    try:
                        out.append({"name": str(getattr(e, "name")), "url": str(getattr(e, "url"))})
                    except Exception:
                        pass
            return out
    except Exception:
        pass
    return []

class SettingsBridge(QObject):
    # Sygnały do QML
    mumbleLinksChanged = Signal(str, 'QVariant')  # server, items
    linksChanged       = Signal(str, 'QVariant')  # alias (na wszelki wypadek)
    settingChanged     = Signal(str, 'QVariant')  # key, value

    def __init__(self, controller=None):
        super().__init__()
        self._controller = controller

    # ===== Geometria okien =====
    @Slot(str, float, float, float, float)
    def saveWindowGeometry(self, name, x, y, w, h):
        try:
            geo.save(name, x, y, w, h)
        except Exception as e:
            print("[ERR] saveWindowGeometry:", e)

    @Slot(str, result='QVariant')
    def loadWindowGeometry(self, name):
        try:
            st = geo.load(name)
            return st or {}
        except Exception as e:
            print("[ERR] loadWindowGeometry:", e)
            return {}

    @Slot()
    @Slot(str)
    def resetWindowGeometry(self, name=""):
        try:
            geo.clear(name or None)
        except Exception as e:
            print("[ERR] resetWindowGeometry:", e)

    # ===== KV (ustawienia) =====
    @Slot(str, result='QVariant')
    def getSetting(self, key):
        try:
            return cfg.get(key, None)
        except Exception as e:
            print("[ERR] getSetting:", e)
            return None

    @Slot(str, 'QVariant')
    def setSetting(self, key, value):
        try:
            cfg.set(key, str(value))
            self.settingChanged.emit(key, value)
            # dopchnij do kontrolera wybrane settingi
            if self._controller:
                if key == "sound_volume":
                    try:
                        self._controller.setVolume(float(value))
                    except Exception:
                        pass
                elif key == "sound_enabled":
                    self._controller.setSoundEnabled(str(value).lower() in ("1", "true", "yes", "on"))
        except Exception as e:
            print("[ERR] setSetting:", e)

    # ===== Sound files =====
    @Slot(result='QVariant')
    def listSoundFiles(self):
        """Zwraca listę nazw plików dźwiękowych z katalogu ``sounds``."""
        try:
            sounds_dir = Path(__file__).resolve().parent / "sounds"
            exts = {".wav", ".mp3", ".ogg"}
            files = []
            if sounds_dir.exists():
                for f in sorted(sounds_dir.iterdir()):
                    if f.is_file() and f.suffix.lower() in exts:
                        files.append(f.name)
            return files
        except Exception as e:
            print("[ERR] listSoundFiles:", e)
            return []

    # ===== Mumble links =====
    @Slot(str, result='QVariant')
    def getMumbleLinks(self, server):
        try:
            return links.get_list(server)
        except Exception as e:
            print("[ERR] getMumbleLinks:", e)
            return []

    @Slot(str, 'QVariant', result=bool)
    def setMumbleLinks(self, server, arr):
        """
        arr – lista obiektów {name, url} z QML.
        Zwraca True/False do QML (żeby można było pokazać komunikat).
        """
        try:
            py_list = _js_to_py_list(arr)
            links.set_all(server, py_list)                 # zapis do SQLite
            # sygnały do UI
            self.mumbleLinksChanged.emit(server, py_list)
            self.linksChanged.emit(server, py_list)
            if self._controller and hasattr(self._controller, "mumbleLinksChanged"):
                self._controller.mumbleLinksChanged.emit(server, py_list)
            return True
        except Exception as e:
            print("[ERR] setMumbleLinks:", e)
            return False
