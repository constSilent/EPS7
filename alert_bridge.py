from __future__ import annotations

import asyncio
import sys
import threading
from pathlib import Path

from PySide6.QtCore import QObject, Signal, Slot
from PySide6.QtGui import QGuiApplication

import config_store as cfg
from overlay import OverlaySystem

if getattr(sys, "frozen", False):
    # exe PyInstaller
    base_path = Path(sys._MEIPASS) / "EA"
else:
    # dev
    base_path = Path(__file__).resolve().parent.parent / "EA"

sys.path.insert(0, str(base_path))

import EA.evealert

class AlertBridge(QObject):
    """Bridge exposing :class:`AlertAgent` to QML.

    The agent from the upstream project is started in a worker thread
    together with its own asyncio event loop.  Interaction with the agent
    is provided via Qt signals/slots so QML can control it without
    blocking the UI thread.
    """

    # Signals to QML
    statusChanged = Signal(str)
    enemyDetected = Signal()
    factionDetected = Signal()
    logMessage = Signal(str)

    def __init__(self) -> None:
        super().__init__()
        self._thread: threading.Thread | None = None
        self._loop: asyncio.AbstractEventLoop | None = None
        self._agent = None
        self._main: object | None = None

        # Overlay for region selection
        self._overlay = OverlaySystem()
        self._overlay.regionSelected.connect(self.recordRegion)
        self._overlay_kind: str | None = None
        self._current_monitor: int | None = None

    # ------------------------------------------------------------------
    # internal helpers
    def _emit_log(self, msg: str) -> None:
        try:
            self.logMessage.emit(str(msg))
        except Exception:
            pass

    def _run_agent(self) -> None:
        """Worker thread entry point."""
        try:
            # Each thread needs its own event loop
            self._loop = asyncio.new_event_loop()
            asyncio.set_event_loop(self._loop)

            # Make the upstream package importable
            #pkg_path = Path(__file__).resolve().parent / "EA"
            #sys.path.append(str(pkg_path))
            from evealert.tools import windowscapture as wc
            import mss, numpy as np

            def _bgr_screenshot(self, y1, x1, x2, y2):
                """Return a BGR screenshot of the requested region.

                The upstream ``WindowCapture.get_screenshot_value`` expects the
                capture region coordinates and returns a tuple ``(image,
                raw_screenshot)``.  The custom implementation mirrors this API
                but uses :mod:`mss` directly and converts the image into the
                colour format expected by the vision routines.  The returned
                image is in BGR order, matching what the downstream vision
                routines expect.
                """

                monitor = {
                    "top": y1,
                    "left": x1,
                    "width": x2 - x1,
                    "height": y2 - y1,
                }
                with mss.mss() as sct:
                    sct_img = sct.grab(monitor)
                img = np.array(sct_img)[:, :, :3]  # BGRA → BGR
                return img, sct_img       # return BGR image and raw grab

            wc.WindowCapture.get_screenshot_value = _bgr_screenshot

            from evealert.manager.alertmanager import AlertAgent  # type: ignore
        except Exception as exc:  # import failures etc.
            self._emit_log(f"Failed to initialise AlertAgent: {exc}")
            self.statusChanged.emit("error")
            return

        bridge = self

        class _Setting:
            """Lightweight settings adapter for the upstream agent.

            ``AlertAgent`` expects a ``main.menu.setting`` object exposing a
            :py:meth:`load_settings` function and an ``is_changed`` property.
            The nested class fulfils this contract and additionally logs the
            resolved alert coordinates so that users can verify the final
            detection region after monitor offsets have been applied.
            """

            def __init__(self, log_cb) -> None:
                self.changed = False
                self.system_name = type("_Sys", (), {"get": lambda self: ""})()
                self._log_cb = log_cb

            @property
            def is_changed(self) -> bool:
                return self.changed

            def load_settings(self):
                # Values persisted in ``config_store`` are used when present; otherwise
                # reasonable defaults are provided.  The keys mirror those expected
                # by the upstream ``AlertAgent`` configuration structure.
                self.changed = False

                def _g(key: str, default: int) -> int:
                    try:
                        return int(cfg.get(key, str(default)) or default)
                    except Exception:
                        return default

                detection = _g("detection_scale", 90)
                faction = _g("faction_scale", 90)
                cooldown = _g("cooldown_timer", 30)
                name = cfg.get("server_name", "") or ""
                system = cfg.get("server_system", "") or ""
                mute = cfg.get_bool("server_mute", False)

                monitor_idx = _g("alert_monitor", 0)
                offset_x = 0
                offset_y = 0
                try:
                    screens = QGuiApplication.screens()
                    if 0 <= monitor_idx < len(screens):
                        geom = screens[monitor_idx].geometry()
                        offset_x = geom.x()
                        offset_y = geom.y()
                except Exception:
                    pass

                raw_x1 = _g("alert_region_x1", 0)
                raw_y1 = _g("alert_region_y1", 0)
                raw_x2 = _g("alert_region_x2", 100)
                raw_y2 = _g("alert_region_y2", 100)

                x1 = raw_x1 + offset_x
                y1 = raw_y1 + offset_y
                x2 = raw_x2 + offset_x
                y2 = raw_y2 + offset_y

                self._log_cb(
                    f"Alert region resolved to ({x1}, {y1}) – ({x2}, {y2})"
                )

                return {
                    "alert_region_1": {
                        "x": x1,
                        "y": y1,
                    },
                    "alert_region_2": {
                        "x": x2,
                        "y": y2,
                    },
                    "faction_region_1": {
                        "x": _g("faction_region_x1", 0),
                        "y": _g("faction_region_y1", 0),
                    },
                    "faction_region_2": {
                        "x": _g("faction_region_x2", 100),
                        "y": _g("faction_region_y2", 100),
                    },
                    "detectionscale": {"value": detection},
                    "faction_scale": {"value": faction},
                    "cooldown_timer": {"value": cooldown},
                    "server": {
                        "name": name,
                        "system": system,
                        "mute": mute,
                    },
                }

        class _Main:
            def __init__(self, br: AlertBridge) -> None:
                self.bridge = br
                self.menu = type("Menu", (), {"setting": _Setting(bridge._emit_log)})()
                self.webhook = None

            # Methods consumed by AlertAgent ---------------------------------
            def write_message(self, msg: str, _color: str = "") -> None:
                br = self.bridge
                br.logMessage.emit(str(msg))
                text = str(msg)
                if "Enemy" in text:
                    br.enemyDetected.emit()
                if "Faction" in text:
                    br.factionDetected.emit()
                if "started" in text:
                    br.statusChanged.emit("running")
                if "stopped" in text:
                    br.statusChanged.emit("stopped")

            def update_alert_button(self) -> None:
                pass

            def update_faction_button(self) -> None:
                pass

            def open_error_window(self, msg: str) -> None:
                self.bridge.logMessage.emit(str(msg))

        main = _Main(bridge)
        self._main = main
        try:
            self._agent = AlertAgent(main)
            # AlertAgent.start() blocks until stop() is called
            self._agent.start()
        except Exception as exc:
            self._emit_log(f"AlertAgent error: {exc}")
            self.statusChanged.emit("error")
        finally:
            self.statusChanged.emit("stopped")

    def _reload_settings(self) -> None:
        """Mark settings as changed and reload them in the agent."""
        if self._loop and self._agent:
            def _apply():
                try:
                    if self._main:
                        try:
                            # Update webhook instance
                            url = cfg.get("server_name", "") or ""
                            system = cfg.get("server_system", "") or ""
                            if url:
                                try:
                                    from dhooks_lite import Webhook
                                    self._main.webhook = Webhook(url, username=system or None)
                                except Exception:
                                    self._main.webhook = None
                            else:
                                self._main.webhook = None
                            self._main.menu.setting.changed = True
                        except Exception:
                            pass
                    self._agent.load_settings()
                except Exception as exc:
                    self._emit_log(f"Reload error: {exc}")

            self._loop.call_soon_threadsafe(_apply)

    # ------------------------------------------------------------------
    # Qt slots ---------------------------------------------------------
    @Slot()
    def start(self) -> None:
        """Start the alert agent in a worker thread."""
        if self._thread and self._thread.is_alive():
            return
        self.statusChanged.emit("starting")
        self._thread = threading.Thread(target=self._run_agent, daemon=True)
        self._thread.start()

    @Slot()
    def stop(self) -> None:
        """Stop the running alert agent."""
        if self._loop and self._agent:
            try:
                self._loop.call_soon_threadsafe(self._agent.stop)
                self._loop.call_soon_threadsafe(self._loop.stop)
            except Exception as exc:
                self._emit_log(f"Stop error: {exc}")
        if self._thread:
            self._thread.join(timeout=1)
            self._thread = None
        self.statusChanged.emit("stopped")

    @Slot()
    def toggleVision(self) -> None:
        """Toggle display of the regular vision debug window."""
        if self._loop and self._agent:
            def _apply() -> None:
                try:
                    self._agent.set_vision()
                except Exception as exc:
                    self._emit_log(f"Vision toggle error: {exc}")

            self._loop.call_soon_threadsafe(_apply)

    @Slot()
    def toggleFactionVision(self) -> None:
        """Toggle display of the faction vision debug window."""
        if self._loop and self._agent:
            def _apply() -> None:
                try:
                    self._agent.set_vision_faction()
                except Exception as exc:
                    self._emit_log(f"Faction vision toggle error: {exc}")

            self._loop.call_soon_threadsafe(_apply)

    # ------------------------------------------------------------------
    # Settings accessors -----------------------------------------------
    @Slot(result=str)
    def getWebhookUrl(self) -> str:
        return cfg.get("server_name", "") or ""

    @Slot(str)
    def setWebhookUrl(self, url: str) -> None:
        cfg.set("server_name", url)
        self._reload_settings()

    @Slot(result=str)
    def getSystemName(self) -> str:
        return cfg.get("server_system", "") or ""

    @Slot(str)
    def setSystemName(self, name: str) -> None:
        cfg.set("server_system", name)
        self._reload_settings()

    @Slot(result=bool)
    def getMute(self) -> bool:
        return cfg.get_bool("server_mute", False)

    @Slot(bool)
    def setMute(self, mute: bool) -> None:
        cfg.set_bool("server_mute", bool(mute))
        self._reload_settings()

    @Slot(result=int)
    def getDetectionScale(self) -> int:
        try:
            return int(cfg.get("detection_scale", "90") or 90)
        except Exception:
            return 90

    @Slot(int)
    def setDetectionScale(self, value: int) -> None:
        try:
            cfg.set("detection_scale", int(value))
        except Exception:
            cfg.set("detection_scale", value)
        self._reload_settings()

    @Slot(result=int)
    def getCooldownTimer(self) -> int:
        try:
            return int(cfg.get("cooldown_timer", "30") or 30)
        except Exception:
            return 30

    @Slot(int)
    def setCooldownTimer(self, value: int) -> None:
        try:
            cfg.set("cooldown_timer", int(value))
        except Exception:
            cfg.set("cooldown_timer", value)
        self._reload_settings()

    @Slot(result=int)
    def getAlertMonitor(self) -> int:
        """Return the stored monitor index for the alert region."""
        try:
            return int(cfg.get("alert_monitor", "0") or 0)
        except Exception:
            return 0

    @Slot(int)
    def setAlertMonitor(self, monitor: int) -> None:
        """Persist the monitor index used for alert region selection."""
        try:
            cfg.set("alert_monitor", int(monitor))
        except Exception:
            cfg.set("alert_monitor", monitor)
        self._reload_settings()

    @Slot(result=int)
    def getScreenCount(self) -> int:
        """Return the number of available screens."""
        try:
            return len(QGuiApplication.screens())
        except Exception:
            return 1

    @Slot(result="QStringList")
    def getScreenNames(self):
        """Return a list of available screen names."""
        try:
            return [screen.name() for screen in QGuiApplication.screens()]
        except Exception:
            return ["Screen 1"]

    @Slot(result="QVariantMap")
    def getAlertRegion(self):  # type: ignore[override]
        """Return the stored alert region coordinates."""
        def _g(key: str) -> int:
            try:
                return int(cfg.get(key, "0") or 0)
            except Exception:
                return 0

        return {
            "x1": _g("alert_region_x1"),
            "y1": _g("alert_region_y1"),
            "x2": _g("alert_region_x2"),
            "y2": _g("alert_region_y2"),
        }

    # ------------------------------------------------------------------
    # Overlay handling -------------------------------------------------
    def _start_overlay(self, kind: str) -> None:
        self._overlay_kind = kind
        monitor = None
        if kind == "alert":
            try:
                monitor = int(cfg.get("alert_monitor", "0") or 0)
            except Exception:
                monitor = 0
        self._current_monitor = monitor
        self._overlay.start(monitor)

    @Slot()
    def showAlertRegion(self) -> None:
        """Show overlay to select the regular alert region."""
        self._start_overlay("alert")

    @Slot()
    def showFactionRegion(self) -> None:
        """Show overlay to select the faction alert region."""
        self._start_overlay("faction")

    @Slot()
    def hideOverlay(self) -> None:
        """Hide the overlay without storing coordinates."""
        self._overlay.cancel()
        self._overlay_kind = None

    @Slot(int, int, int, int)
    def recordRegion(self, x1: int, y1: int, x2: int, y2: int) -> None:
        """Persist the selected region using :mod:`config_store`."""
        if self._overlay_kind == "faction":
            cfg.set("faction_region_x1", x1)
            cfg.set("faction_region_y1", y1)
            cfg.set("faction_region_x2", x2)
            cfg.set("faction_region_y2", y2)
        else:  # default to alert region
            cfg.set("alert_monitor", self._current_monitor)
            cfg.set("alert_region_x1", x1)
            cfg.set("alert_region_y1", y1)
            cfg.set("alert_region_x2", x2)
            cfg.set("alert_region_y2", y2)
        self._overlay_kind = None
        self._reload_settings()
