from __future__ import annotations

from PySide6.QtCore import Qt, QRect, QPoint, Signal
from PySide6.QtGui import QPainter, QPen, QColor, QCursor
from PySide6.QtWidgets import QApplication, QWidget


class OverlaySystem(QWidget):
    """Fullscreen overlay allowing the user to select a screen region.

    The window is transparent and draws a red rectangle as the user drags
    the mouse.  Once the mouse button is released the rectangle coordinates
    are emitted via :pyattr:`regionSelected` and the overlay hides itself.
    Pressing ``Esc`` cancels the selection.
    """

    regionSelected = Signal(int, int, int, int)

    def __init__(self) -> None:
        super().__init__()
        self.setWindowFlags(
            Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint | Qt.Tool
        )
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.setCursor(Qt.CrossCursor)
        self._start: QPoint | None = None
        self._rect = QRect()

    # ------------------------------------------------------------------
    def _current_screen_geometry(self) -> QRect:
        pos = QCursor.pos()
        for screen in QApplication.screens():
            geom = screen.geometry()
            if geom.contains(pos):
                return geom
        return QApplication.primaryScreen().geometry()

    def start(self, monitor_index: int | None = None) -> None:
        """Show the overlay on the chosen monitor.

        If ``monitor_index`` is ``None`` the screen containing the cursor is
        used.  Otherwise the overlay is displayed on the specified screen
        index.  Out of range indices fall back to the primary screen.
        """

        if monitor_index is None:
            geom = self._current_screen_geometry()
        else:
            screens = QApplication.screens()
            if 0 <= monitor_index < len(screens):
                geom = screens[monitor_index].geometry()
            else:
                geom = QApplication.primaryScreen().geometry()

        self.setGeometry(geom)
        self._rect = QRect()
        self.show()
        self.raise_()

    def cancel(self) -> None:
        """Hide the overlay and reset internal state."""
        self.hide()
        self._start = None
        self._rect = QRect()

    # Qt events --------------------------------------------------------
    def paintEvent(self, _event) -> None:  # type: ignore[override]
        painter = QPainter(self)
        painter.fillRect(self.rect(), QColor(0, 0, 0, 77))
        if not self._rect.isNull():
            painter.setPen(QPen(QColor("red"), 2))
            painter.drawRect(self._rect)

    def mousePressEvent(self, event) -> None:  # type: ignore[override]
        if event.button() == Qt.LeftButton:
            pos = event.position().toPoint()
            self._start = pos
            self._rect = QRect(pos, pos)
            self.update()

    def mouseMoveEvent(self, event) -> None:  # type: ignore[override]
        if self._start is not None:
            self._rect = QRect(self._start, event.position().toPoint())
            self.update()

    def mouseReleaseEvent(self, event) -> None:  # type: ignore[override]
        if event.button() == Qt.LeftButton and self._start is not None:
            self._rect = QRect(self._start, event.position().toPoint()).normalized()
            r = self._rect
            dpr = self.devicePixelRatioF()
            self.regionSelected.emit(
                int(r.left() * dpr),
                int(r.top() * dpr),
                int(r.right() * dpr),
                int(r.bottom() * dpr),
            )
            self.cancel()

    def keyPressEvent(self, event) -> None:  # type: ignore[override]
        if event.key() == Qt.Key_Escape:
            self.cancel()
