import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls.Material
import "popups" as Popups   // <<— moduł z osobnym popupem PING

ApplicationWindow {
    id: root
    visible: true
    title: "EVE Ping Scanner"
    // icon: Qt.resolvedUrl("images/eps.ico")
    flags: Qt.Window | Qt.CustomizeWindowHint |
           Qt.WindowTitleHint | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint

    // Paleta
    property color clrBg:        "#0b0f12"
    property color clrPanel:     "#0e141a"
    property color clrCard:      "#121a22"
    property color clrBorder:    "#1f2a33"
    property color clrAccent:    "#3bd1c6"
    property color clrAccentHi:  "#56e0d5"
    property color clrText:      "#cfe7f1"

    // Compact
    property int btnHeight: 40
    property int btnFontPx: 13
    property int topbarH: 40

    Material.theme: Material.Dark
    Material.accent: Material.Teal
    color: clrBg

    // Panel (dla ALERT/SETTINGS/ABOUT)
    property int  contentWidth: 520
    property bool contentOpen: false
    property string currentKey: ""
    property string paneTitle: ""
    // Exposed component for pane headers
    property Component paneHeader: PaneHeader

    // ====== INDYKATOR PLUGINU (HB) ======
    property bool pluginOnline: false
    property double lastHeartbeatMs: 0
    Timer {
        id: hbTimeout
        interval: 12000; repeat: false
        onTriggered: pluginOnline = false
    }
    function fmtTime(ms) {
        if (!ms || ms <= 0) return "-"
        var d = new Date(ms)
        function t(n){ return (n<10?"0":"")+n }
        return t(d.getHours()) + ":" + t(d.getMinutes()) + ":" + t(d.getSeconds())
    }

    width: 216
    height: 497
    minimumWidth: 216
    minimumHeight: 497
    //maximumWidth: width
    maximumHeight: height
    // allow window to expand when showing Settings
    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    // restore/save geometry
    Component.onCompleted: {
        if (typeof controller !== "undefined" && controller !== null) {
            const s = controller.loadWindowState("MAIN")
            if (s) {
                x = s["x"]
                y = s["y"]
            }
        }
    }
    onVisibleChanged: {
        if (!visible && typeof controller !== "undefined" && controller !== null)
            controller.saveWindowState("MAIN", x, y, width, height)
    }
    onClosing: (e) => {
        if (typeof controller !== "undefined" && controller !== null) {
            controller.saveWindowState("MAIN", x, y, width, height)
        }
    }

    // ===== Instancja MODUŁU PING jako osobny plik =====
    Popups.PingPopup {
        id: pingPopup
        clrCard:  root.clrCard
        clrBorder:root.clrBorder
        clrPanel: root.clrPanel
        clrText:  root.clrText
        clrAccent:root.clrAccent
    }

    // MenuButton
    component MenuButton: Button {
        id: btn
        property string key: ""
        Layout.fillWidth: true
        implicitHeight: root.btnHeight
        font.pixelSize: root.btnFontPx
        font.bold: true
        hoverEnabled: true
        background: Rectangle {
            radius: 10
            color: Qt.rgba(59/255,209/255,198/255,
                           root.currentKey === btn.key ? 0.22
                           : btn.down ? 0.18
                           : btn.hovered ? 0.14 : 0.10)
            border.color: root.currentKey === btn.key ? root.clrAccentHi : root.clrBorder
            border.width: 1
        }
        contentItem: Label {
            text: btn.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: root.clrText
            elide: Text.ElideRight
            font.pixelSize: root.btnFontPx
            font.bold: true
        }
    }

    // Shared header for right-side panes
    component PaneHeader: Rectangle {
        id: header
        property alias title: titleLabel.text
        signal closeRequested()
        // whether header (title + close button) should be visible
        property bool showHeader: true

        width: parent ? parent.width : implicitWidth
        height: showHeader ? root.topbarH : 0
        visible: showHeader
        color: root.clrCard
        border.color: root.clrBorder

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Label {
                id: titleLabel
                font.pixelSize: 16
                color: root.clrText
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            ToolButton {
                id: closeBtn
                text: "✕"
                onClicked: header.closeRequested()
                hoverEnabled: true
                background: Rectangle {
                    radius: 8
                    color: Qt.rgba(59/255,209/255,198/255, closeBtn.hovered ? 0.18 : 0.10)
                    border.color: root.clrBorder
                    border.width: 1
                }
                contentItem: Label {
                    text: "✕"
                    color: root.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    // Lewa kolumna
    Rectangle {
        id: leftArea
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 216
        color: root.clrCard
        border.color: root.clrBorder
        radius: 6

        Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: 3; color: root.clrBorder; opacity: 0.8 }

        ColumnLayout {
            anchors {
                left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom
                leftMargin: 12; rightMargin: 12; topMargin: 8; bottomMargin: 8
            }
            spacing: 1

            // PING: tylko popup (żadnego panelu)
            MenuButton {
                text: "PING"
                onClicked: pingPopup.toggle()
            }
            // Pozostałe moduły = panel po prawej
            MenuButton { key: "ALERT";     text: "ALERT";     onClicked: togglePane("ALERT",     "windows/AlertWindow.qml") }
            MenuButton { key: "SETTINGS";  text: "SETTINGS";  onClicked: togglePane("SETTINGS",  "windows/SettingsWindow.qml") }
            MenuButton { key: "ABOUT";     text: "ABOUT";     onClicked: togglePane("ABOUT",     "windows/AboutWindow.qml") }
            //MenuButton { text: "EXIT"; onClicked: controller ? controller.quit() : Qt.quit() }
            Item { Layout.fillHeight: true }

            Image {
                Layout.fillWidth: true
                fillMode: Image.PreserveAspectFit
                source: "images/inilog.png"
                opacity: 0.5
            }

            Item { Layout.fillHeight: true }
            // --- VERSION BOX (nad paskiem statusu) ---
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 2

            Label {
                text: "v 7.0.0 - Luna"
                color: "#9bb0bd"
                opacity: 0.9
                font.pixelSize: 12
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                Layout.alignment: Qt.AlignHCenter
            }
            Label {
                text: "Dev: Jayzen"
                color: "#9bb0bd"
                opacity: 0.75
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
                Layout.alignment: Qt.AlignHCenter
            }
            Label {
                text: "Co-Dev/QA: GlassBlunt"
                color: "#9bb0bd"
                opacity: 0.75
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
                Layout.alignment: Qt.AlignHCenter
            }
        }


            // ====== STATUS BAR (dół przycisków) ======
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 8
                color: "#0d151c"
                border.color: root.clrBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    // kółko statusu
                    Rectangle {
                        width: 10; height: 10; radius: 5
                        color: root.pluginOnline ? "#00ff44" : "#ff4444"
                        border.color: root.pluginOnline ? "#1d7f3a" : "#7f1d1d"
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Label {
                        text: root.pluginOnline ? "Plugin: Online" : "Plugin: Offline"
                        color: root.clrText
                        font.pixelSize: 12
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        text: "HB: " + fmtTime(root.lastHeartbeatMs)
                        color: "#9bb0bd"
                        font.pixelSize: 12
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }
        }
    }

    // Prawy panel (tylko ALERT/SETTINGS/ABOUT)
    Rectangle {
        id: rightArea
        anchors {left: leftArea.right; top: parent.top; bottom: parent.bottom }
        width: 0
        color: root.clrPanel
        border.color: root.clrBorder
        radius: 6
        clip: true
        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        onWidthChanged: {
        if (!contentOpen && width === 0) {
            paneLoader.source = "";
            paneTitle = "";
            currentKey = "";
            topbar.showHeader = true;
        }
    }

        PaneHeader {
            id: topbar
            width: parent.width
            anchors.top: parent.top
            title: paneTitle
            onCloseRequested: closePane()
        }

        Loader {
            id: paneLoader
            anchors {
                left: parent.left
                right: parent.right
                top: topbar.showHeader ? topbar.bottom : parent.top
                bottom: parent.bottom
            }
        }
    }

    // Pingi + heartbeat z pluginu
    Connections {
        target: controller
        function onPingReceived(from, message, id) {
            var sender = "Unknown"
            var content = message || ""
            var m = (message || "").match(/^\[([^\]]+)\]:\s*([\s\S]*)$/)
            if (m) { sender = m[1]; content = m[2] }
            pingPopup.showPing(from, sender, content)
        }
        function onHeartbeat() {
            root.pluginOnline = true
            root.lastHeartbeatMs = Date.now()
            hbTimeout.restart()
        }
    }

    // Panel helpers
    function togglePane(key, qmlPath) {
        if (contentOpen && currentKey === key) {
            closePane(); // zwijamy panel
            return;
        }
        if (contentOpen && currentKey !== key) {
            // panel otwarty, zmiana zawartości
            paneLoader.setSource(qmlPath, {"main": root});
            paneTitle = key;
            currentKey = key;
            return;
        }
        // panel nieotwarty
        openPane(key, qmlPath);
    }
    // OTWIERANIE PANELU
    function openPane(key, qmlPath) {
        currentKey = key;
        paneTitle = key;
        topbar.showHeader = !["SETTINGS","ALERT","ABOUT"].includes(key);
        paneLoader.setSource(qmlPath, { "main": root });
        contentOpen = true;

        // animacja całego okna w prawo
        rightArea.width = contentWidth;
        root.width = leftArea.width + contentWidth;
    }

    // ZAMYKANIE PANELU
    function closePane() {
        if (!contentOpen) return;
        contentOpen = false;

        // animacja zwijania
        rightArea.width = 0;
        root.width = leftArea.width;

        Qt.callLater(function() {
            if (!contentOpen) {
                paneLoader.source = "";
                paneTitle = "";
                currentKey = "";
                topbar.showHeader = true;
            }
        });
    }
}
