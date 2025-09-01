// components/PingContent.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import "ping" as Ping   // LogView.qml
import "../utils/Highlighter.js" as Highlighter

Item {
    id: root
    anchors.fill: parent

    // --- Paleta ---
    property color clrCard:   "#121a22"
    property color clrBorder: "#1f2a33"
    property color clrPanel:  "#0e141a"
    property color clrText:   "#cfe7f1"
    property color clrAccent: "#3bd1c6"

    // (zostawiamy dla kompatybilności — ale kosz i tak patrzy na log.count)
    property bool hasMessages: false
    function clearLog() { log.clear(); hasMessages = false }
    function clearMessages() { clearLog() }

    // stuby statusu (opcjonalnie)
    function setOnline()  {}
    function setOffline() {}

    // --- Linki Mumble ---
    property string currentServer: "MAIN"
    ListModel { id: mainLinksModel }
    ListModel { id: mirrorLinksModel }

    // ===== API dla PingPopup =====
    function addMessage(channel, sender, content, playSound) {
        const t = new Date();

        function two(n) { return String(n).padStart(2, "0"); }

        // lokalny czas = LT
        const localStr = [t.getHours(), t.getMinutes(), t.getSeconds()].map(two).join(":");
        // ET = EVE Time = UTC
        const eveStr   = [t.getUTCHours(), t.getUTCMinutes(), t.getUTCSeconds()].map(two).join(":");

        function esc(s) {
            return String(s == null ? "" : s)
                .replace(/&/g,"&amp;")
                .replace(/</g,"&lt;")
                .replace(/>/g,"&gt;");
        }

        const html = `[LT: ${localStr} / ET: ${eveStr}] `
            + `<span style="color:red;">${esc(channel)}</span> `
            + `<span style="color:#39e39f;">${esc(sender)}</span><br>`
            + `<span style="color:#00fff7;">${Highlighter.colorizeContent(String(content))}</span>`;

        log.add(html, Date.now());
        hasMessages = true;

        // if (playSound && typeof pingSound !== "undefined") pingSound.play();
    }


    function setLinks(server, arr) {
        const lm = (server === "MAIN") ? mainLinksModel : mirrorLinksModel
        lm.clear()
        for (let i=0;i<(arr||[]).length;i++) {
            const e = arr[i]
            if (e && e.name && e.url) lm.append({ "name": e.name, "url": e.url })
        }
    }

    function loadLinksFromDb() {
        try { setLinks("MAIN",   settings.getMumbleLinks("MAIN")   || []) } catch(e) {}
        try { setLinks("MIRROR", settings.getMumbleLinks("MIRROR") || []) } catch(e) {}
    }

    Connections { target: settings;   function onLinksChanged(server, arr)             { setLinks(server, arr) } }
    Connections { target: controller; function onMumbleLinksChanged(server, arr) { setLinks(server, arr) } }

    Component.onCompleted: loadLinksFromDb()

    // ====== UI ======
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        // --- LOG (najnowsze na górze) + ikona kosza jako overlay ---
        Item {
            id: logArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            Ping.LogView {
                id: log
                anchors.fill: parent
                clrPanel:  root.clrPanel
                clrBorder: root.clrBorder
                clrText:   root.clrText
            }

            // KOSZ — pojawia się tylko gdy są wpisy
            Button {
                id: trashBtn
                anchors.top:   log.top
                anchors.right: log.right
                anchors.margins: 8
                visible: log.count > 0
                hoverEnabled: true
                padding: 0
                leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 32
                implicitHeight: 28
                z: 10
                onClicked: clearMessages()

                background: Rectangle {
                    radius: 6
                    border.width: 1
                    border.color: trashBtn.hovered ? Qt.rgba(59/255,209/255,198/255, 0.6) : root.clrBorder
                    color: trashBtn.pressed ? "#0b131b"
                         : trashBtn.hovered ? "#142130"
                         : "#0f1822"
                    opacity: 0.95
                }

                // Rysowana ikonka kosza (stabilna na każdym systemie)
                contentItem: Item {
                    anchors.fill: parent
                Item {
                    anchors.centerIn: parent
                    width: 14; height: 14
                    // kubełek
                    Rectangle {
                        x: 1; y: 4; width: 12; height: 9
                        radius: 2
                        color: "transparent"
                        border.color: root.clrText
                        border.width: 1
                    }
                    // pokrywka
                    Rectangle { x: 3; y: 2; width: 8; height: 2; radius: 1; color: root.clrText }
                    // uchwyt
                    Rectangle { x: 6; y: 0; width: 2; height: 2; radius: 1; color: root.clrText }
                }

                opacity: trashBtn.hovered ? 1.0 : 0.85
                Behavior on opacity { NumberAnimation { duration: 120 } }

                ToolTip.visible: trashBtn.hovered
                ToolTip.text: "Wyczyść log"
                ToolTip.delay: 250
            }
        }
    }

        // --- Quick Connect (wysokość dynamiczna wg liczby kafli, 4 w rzędzie) ---
        Frame {
            Layout.fillWidth: true
            Layout.minimumHeight: (qcHeader ? qcHeader.height : 40) + calcBodyH()  // nie zmniejszaj poniżej wszystkich kafli
            Layout.preferredHeight: Layout.minimumHeight  // początkowa wysokość
            padding: 0
            background: Rectangle { radius: 8; color: clrCard; border.color: clrBorder; border.width: 1 }

            Item {
                anchors.fill: parent

                // Header
                Item {
                    id: qcHeader
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 40

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: currentServer === "MAIN" ? "Mumble Connect (MAIN)" : "Mumble Connect (MIRROR)"
                        color: currentServer === "MAIN" ? "#00ff44" : "#ff4444"
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Button {
                        id: toggleSrv
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        height: 32
                        padding: 0
                        hoverEnabled: true
                        ToolTip.visible: toggleSrv.hovered
                        ToolTip.delay: 300
                        ToolTip.text: currentServer === "MAIN" ? "Przełącz na MIRROR" : "Przełącz na MAIN"
                        onClicked: currentServer = (currentServer === "MAIN" ? "MIRROR" : "MAIN")

                        background: Rectangle {
                            anchors.fill: parent
                            radius: 8
                            border.width: 1
                            border.color: toggleSrv.hovered ? Qt.rgba(59/255,209/255,198/255, 0.6) : clrBorder
                            color: toggleSrv.pressed ? "#0b131b"
                                   : toggleSrv.hovered ? "#142130"
                                   : "#0f1822"
                        }
                        contentItem: Item {
                        anchors.fill: parent
                        baselineOffset: 0

                        Text {
                            text: "\u21C6"     // ⇆
                            anchors.centerIn: parent
                            font.family: "Segoe UI Symbol"
                            font.pixelSize: 18
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: clrText
                            renderType: Text.NativeRendering
                            y: -5
                        }
                    }
                }
                }

                // Body
                Flickable {
                    id: qcBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.top: qcHeader.bottom
                    clip: true
                    contentWidth: width
                    contentHeight: Math.max(flow.implicitHeight, height)
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 8 }

                    Flow {
                        id: flow
                        width: qcBody.width - 16
                        x: 8; y: 8
                        spacing: 6

                        // ZAWSZE 4 kolumny
                        property int columns: 4
                        // szerokość kafla tak, aby 4 zawsze się mieściły
                        property int tileW: Math.floor((width - (columns - 1) * spacing) / columns)
                        property int tileH: 34

                        Repeater {
                            model: currentServer === "MAIN" ? mainLinksModel : mirrorLinksModel
                            delegate: Item {
                                width: flow.tileW
                                height: flow.tileH

                                Button {
                                    id: btn
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (url) Qt.openUrlExternally(url)

                                    background: Rectangle {
                                        radius: 8
                                        border.width: 1
                                        border.color: btn.hovered ? Qt.rgba(59/255,209/255,198/255, 0.45) : clrBorder
                                        color: btn.pressed ? "#0b131b"
                                             : btn.hovered ? "#141e2a"
                                             : "#0f1722"
                                    }

                                    contentItem: Label {
                                        text: name
                                        color: buttonColor(name)
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.bold: true
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                        wrapMode: Text.NoWrap
                                    }
                                }
                            }
                        }
                    }
                }
            }

            function calcBodyH() {
                if (!flow) return 160
                const count = (currentServer === "MAIN" ? mainLinksModel.count : mirrorLinksModel.count)
                const cols  = Math.max(1, flow.columns || 1)   // -> 4
                const tileH = flow.tileH || 34
                const gap   = flow.spacing || 6
                const pad   = 16 // x:8, y:8

                const rows = Math.max(1, Math.ceil(count / cols))
                return pad + rows * tileH + (rows - 1) * gap + pad
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: clrCard
        border.color: clrBorder
        border.width: 1
        z: -1
    }

    function buttonColor(name) {
        const n = (name || "").trim().toLowerCase()
        if (n === "sec green") return "#00ff44"
        if (n === "sec blue")  return "#00a2ff"
        if (/^roam\s+(?:[1-3]|i|ii|iii)$/.test(n)) return "#ff7d03"
        if (/^purple\s+(?:[1-9]|10|i|ii|iii|iv|v|vi|vii|viii|ix|x)$/.test(n)) return "#b56bff"
        if (n === "umbrella" || n === "fleet help")  return "#ff4444"
        if (n === "afk")       return "#ffffff"
        if (n === "4s stand" || n === "4s silent room") return "#ffffff"
        return clrAccent
    }
}
