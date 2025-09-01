// popups/PingPopup.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import "../components" as Comps

Window {
    id: popup
    visible: false
    width: 520
    height: 520
    minimumWidth: 420
    minimumHeight: 380
    color: "transparent"
    title: "EVE Ping Scanner"
    // normalne okno (belka systemowa), bez AlwaysOnTop
    flags: Qt.Window | Qt.WindowTitleHint | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint

    // Paleta spójna z resztą
    property color clrCard:   "#121a22"
    property color clrBorder: "#1f2a33"
    property color clrPanel:  "#0e141a"
    property color clrText:   "#cfe7f1"
    property color clrAccent: "#3bd1c6"

    // restore/save geometry
    Component.onCompleted: {
        if (typeof controller !== "undefined" && controller !== null) {
            const s = controller.loadWindowState("PING")
            if (s && s["w"] > 0 && s["h"] > 0) {
                x = s["x"]; y = s["y"]; width = s["w"]; height = s["h"]
            }
        }
    }
    onVisibleChanged: {
        if (!visible && typeof controller !== "undefined" && controller !== null) {
            controller.saveWindowState("PING", x, y, width, height)
        } else if (visible && typeof controller !== "undefined" && controller !== null) {
            const s = controller.loadWindowState("PING")
            if (s && s["w"] > 0 && s["h"] > 0) {
                x = s["x"]; y = s["y"]; width = s["w"]; height = s["h"]
            }
        }
    }
    onClosing: (e) => {
        if (typeof controller !== "undefined" && controller !== null) {
            controller.saveWindowState("PING", x, y, width, height)
        }
        e.accepted = false
        visible = false
    }

    // API – pokazanie pingu (z dźwiękiem jeśli dostępny)
    function showPing(channel, sender, content, playSound) {
        if (playSound && controller && controller.playSound)
            controller.playSound()

        if (visibility === Window.Minimized)
            visibility = Window.Windowed
        visible = true

        // tymczasowo ustaw AlwaysOnTop, by okno wyszło na wierzch
        let oldFlags = flags
        flags |= Qt.WindowStaysOnTopHint
        raise()
        requestActivate()
        Qt.callLater(function() { flags = oldFlags })

        if (pingContent && typeof pingContent.addMessage === "function")
            pingContent.addMessage(channel || "Plugin", sender || "", content || "", playSound)
    }

    // Toggle z menu głównego
    function toggle() {
        visible = !visible
        if (visible) { raise(); requestActivate() }
    }

    // Tło okna
    Rectangle {
        anchors.fill: parent
        radius: 10
        color: clrCard
        border.color: clrBorder
        border.width: 1
    }

    // Zawartość (log + Mumble) – bez żadnych przycisków „Clear” tutaj
    Comps.PingContent {
        id: pingContent
        anchors.fill: parent
        anchors.margins: 10
        clrCard:   popup.clrCard
        clrBorder: popup.clrBorder
        clrPanel:  popup.clrPanel
        clrText:   popup.clrText
        clrAccent: popup.clrAccent
    }

    // Heartbeat -> opcjonalne „online” w PingContent (jeśli ma taki handler)
    Connections {
        target: controller
        function onHeartbeat() {
            if (pingContent && typeof pingContent.setOnline === "function")
                pingContent.setOnline()
        }
    }
}
