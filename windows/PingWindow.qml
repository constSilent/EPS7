import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls.Material
import QtQml

Item {
    // z main.qml
    property var main
    anchors.fill: parent

    // --- STAN ---
    property bool online: false
    property string currentServer: "MAIN"
    property int radarSize: 24
    property int radarPadRight: 10

    // Watchdog heartbeatu (12 s)
    Timer { id: hbTimeout; interval: 12000; repeat: false; onTriggered: setOffline() }

    // Auto-clear po 5 min od ostatniego pinga
    Timer { id: autoClearTimer; interval: 5 * 60 * 1000; running: false; repeat: false; onTriggered: clearMessages() }

    // Pulsowanie OFFLINE
    Timer { id: pulseTimer; interval: 30; running: !online; repeat: true; onTriggered: radarCanvas.requestPaint() }

    // Heartbeat (opcjonalnie — main.qml też to robi)
    Connections {
        target: controller
        function onHeartbeat() { setOnline() }
    }

    function setOnline()  { online = true;  statusLabel.text = "Online";  statusLabel.color = "#00ff44"; hbTimeout.restart(); radarCanvas.requestPaint() }
    function setOffline() { online = false; statusLabel.text = "Offline"; statusLabel.color = "#ff4444"; radarCanvas.requestPaint() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Pasek tytułu
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                spacing: 6

                Canvas {
                    id: radarCanvas
                    property real angle: 0
                    width: radarSize + radarPadRight
                    height: radarSize
                    onPaint: {
                        const ctx = getContext("2d"); ctx.reset(); ctx.clearRect(0,0,width,height)
                        const size = radarSize, cx = size*0.66, cy = size*0.66, r = size*0.30

                        ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2)
                        ctx.strokeStyle = "rgba(255,255,255,0.12)"; ctx.lineWidth = 1; ctx.stroke()

                        if (online) {
                            ctx.beginPath()
                            const sweep = 70*Math.PI/180, a0 = angle, a1 = angle + sweep
                            ctx.moveTo(cx,cy); ctx.arc(cx,cy,r,a0,a1,false); ctx.closePath()
                            ctx.fillStyle = "rgba(255,255,255,0.28)"; ctx.fill()
                            radarCanvas.angle = (radarCanvas.angle - 6*Math.PI/180) % (Math.PI*2)
                        } else {
                            const t = Date.now()/300.0, intensity = (Math.sin(t)+1)/2, red = Math.floor(100+intensity*155)
                            ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2); ctx.closePath()
                            ctx.fillStyle = `rgba(${red},0,0,0.75)`; ctx.fill()
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: { online = !online; if (online) hbTimeout.restart(); radarCanvas.requestPaint();
                                     statusLabel.text = online ? "Online" : "Offline"
                                     statusLabel.color = online ? "#00ff44" : "#ff4444" }
                    }
                }

                Label {
                    id: statusLabel
                    text: online ? "Online" : "Offline"
                    color: online ? "#00ff44" : "#ff4444"
                    font.pixelSize: 12
                    font.bold: true
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Label {
                text: "PING"
                font.pixelSize: 8
                font.bold: true
                color: main ? main.clrText : "white"
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.fillWidth: true
            }

            Button {
                id: clearBtn
                text: "Clear"
                onClicked: clearMessages()
                background: Rectangle {
                    radius: 8
                    color: Qt.rgba(59/255,209/255,198/255, clearBtn.hovered ? 0.18 : 0.10)
                    border.color: main ? main.clrBorder : "#2a2a2a"
                    border.width: 1
                }
                contentItem: Label {
                    text: clearBtn.text
                    color: main ? main.clrText : "#eaeaea"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                implicitHeight: 28
                implicitWidth: 80
            }
        }

        // Log pingów
        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            ScrollBar.vertical.interactive: true
            ScrollBar.vertical.width: 6
            background: Rectangle {
                radius: 8
                color: main ? main.clrCard : "#111"
                border.color: main ? main.clrBorder : "#222"
                border.width: 1
            }

            Column {
                id: pingColumn
                width: scroll.width - 16
                spacing: 6
                anchors.margins: 8
            }
        }

        // Quick Connect (jak wcześniej)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: childrenRect.height
            Layout.preferredHeight: quickTitleRow.implicitHeight + quickGrid.implicitHeight + 22
            radius: 8
            color: main ? main.clrCard : "#121a22"
            border.color: main ? main.clrBorder : "#1f2a33"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                RowLayout {
                    id: quickTitleRow
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        id: quickLabel
                        text: currentServer === "MAIN" ? "Mumble Connect (MAIN)" : "Mumble Connect (MIRROR)"
                        color: currentServer === "MAIN" ? "#00ff44" : "#ff4444"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Button {
                        id: toggleSrv
                        text: "⇆"
                        implicitWidth: 30
                        implicitHeight: 24
                        onClicked: { currentServer = (currentServer === "MAIN" ? "MIRROR" : "MAIN") }
                        background: Rectangle { radius: 6; color: Qt.rgba(59/255,209/255,198/255, toggleSrv.hovered ? 0.18 : 0.10); border.color: main ? main.clrBorder : "#2a2a2a"; border.width: 1 }
                        contentItem: Label { text: toggleSrv.text; color: main ? main.clrText : "#eaeaea"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    }
                    Button {
                        id: closeBtn
                        text: "Zamknij"
                        implicitWidth: 80
                        implicitHeight: 24
                        onClicked: main.closePane()
                        background: Rectangle { radius: 6; color: Qt.rgba(59/255,209/255,198/255, closeBtn.hovered ? 0.18 : 0.10); border.color: main ? main.clrBorder : "#2a2a2a"; border.width: 1 }
                        contentItem: Label { text: closeBtn.text; color: main ? main.clrText : "#eaeaea"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    }
                }

                GridLayout {
                    id: quickGrid
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    columns: 4
                    rowSpacing: 2
                    columnSpacing: 2

                    Repeater {
                        model: currentServer === "MAIN" ? mainLinksModel : mirrorLinksModel
                        delegate: Button {
                            required property string name
                            required property string url
                            text: name
                            Layout.fillWidth: true
                            implicitHeight: 24
                            onClicked: Qt.openUrlExternally(url)
                            background: Rectangle { radius: 6; color: "#121822"; border.color: main ? main.clrBorder : "#2a2a2a"; border.width: 1 }
                            contentItem: Label {
                                text: name
                                color: buttonColor(name)
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.bold: true
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }


    function buttonColor(name) {
        const n = (name || "").trim().toLowerCase()
        if (n === "sec green") return "#00ff44"
        if (n === "sec blue")  return "#00a2ff"
        if (/^roam\s+(?:[1-3]|i|ii|iii)$/.test(n)) return "#ff7d03"
        if (/^purple\s+(?:[1-9]|10|i|ii|iii|iv|v|vi|vii|viii|ix|x)$/.test(n)) return "#b56bff"
        if (n === "umbrella")  return "#ff4444"
        if (n === "afk")       return "#ffffff"
        if (n === "4s stand" || n === "4s silent room") return "#ffffff"
        return "#00fff7"
    }

    function htmlEscape(s) {
        return (s || "").toString().replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;")
    }
}
