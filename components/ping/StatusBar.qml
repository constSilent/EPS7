// components/ping/StatusBar.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property bool online: false
    property string titleText: "PING"
    property color clrText:   "#cfe7f1"
    property color clrBorder: "#1f2a33"
    property color clrCard:   "#121a22"
    property int radarSize: 32
    property int radarPadRight: 12
    signal clearRequested()
    implicitHeight: 40
    width: parent ? parent.width : 400

    RowLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            spacing: 0
            Canvas {
                id: statusCanvas
                property real angle: 0
                width: radarSize + radarPadRight
                height: radarSize
                onPaint: {
                    const ctx = getContext("2d"); ctx.reset(); ctx.clearRect(0,0,width,height)
                    const size = radarSize, cx = size*0.66, cy = size*0.66, r = size*0.30
                    ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2)
                    ctx.strokeStyle = "rgba(255,255,255,0.12)"; ctx.lineWidth = 1; ctx.stroke()
                    if (root.online) {
                        const sweep = 70*Math.PI/180, a0 = angle, a1 = angle + sweep
                        ctx.beginPath(); ctx.moveTo(cx,cy); ctx.arc(cx,cy,r,a0,a1,false); ctx.closePath()
                        ctx.fillStyle = "rgba(255,255,255,0.28)"; ctx.fill()
                        statusCanvas.angle = (statusCanvas.angle - 6*Math.PI/180) % (Math.PI*2)
                    } else {
                        const t = Date.now()/300.0, intensity = (Math.sin(t)+1)/2, red = Math.floor(100+intensity*155)
                        ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2); ctx.closePath()
                        ctx.fillStyle = `rgba(${red},0,0,0.75)`; ctx.fill()
                    }
                }
                Timer { interval: 30; running: true; repeat: true; onTriggered: statusCanvas.requestPaint() }
            }
            Label {
                id: statusLabel
                text: root.online ? "Online" : "Offline"
                color: root.online ? "#00ff44" : "#ff4444"
                font.pixelSize: 12
                font.bold: true
                verticalAlignment: Text.AlignVCenter
            }
        }

        Label {
            text: root.titleText
            font.pixelSize: 16
            font.bold: true
            color: clrText
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        Button {
            id: clearBtn
            text: "Clear"
            implicitHeight: 30
            implicitWidth: 80
            onClicked: root.clearRequested()
            background: Rectangle {
                radius: 8
                color: Qt.rgba(59/255,209/255,198/255, clearBtn.hovered ? 0.18 : 0.10)
                border.color: clrBorder
                border.width: 1
            }
            contentItem: Label {
                text: clearBtn.text
                color: clrText
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.bold: true
            }
        }
    }
}
