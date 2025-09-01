// components/ping/LogView.qml
import QtQuick
import QtQuick.Controls

Item {
    id: root
    anchors.fill: parent

    // Paleta zewnętrzna
    property color clrPanel:  "#0e141a"
    property color clrBorder: "#1f2a33"
    property color clrText:   "#cfe7f1"

    // how long an entry stays bright (5 min)
    property int freshnessMs: 5 * 60 * 1000
    // current time updated periodically
    property double now: Date.now()

    Timer {
        id: nowTimer
        interval: 30 * 1000
        repeat: true
        running: true
        onTriggered: root.now = Date.now()
    }
    Component.onDestruction: nowTimer.stop()

    // API widoczne na zewnątrz:
    //  - count      -> ile wpisów (używane w PingContent do pokazywania kosza)
    //  - add(html, tsMs)  -> dodaj wiadomość (NA GÓRĘ listy)
    //  - clear()    -> wyczyść log
    property int count: msgModel.count

    function add(html, tsMs) {
        msgModel.insert(0, { "html": String(html || ""), "ts": Number(tsMs || Date.now()) })
        // auto-scroll do góry (najnowsze na górze): ustawiamy contentY = 0
        Qt.callLater(function(){ flick.contentY = 0 })
    }

    function clear() {
        msgModel.clear()
    }

    // model
    ListModel { id: msgModel }

    // UI
    Rectangle {
        anchors.fill: parent
        radius: 8
        color: clrPanel
        border.color: clrBorder
        border.width: 1
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 8 }

        Column {
            id: col
            width: flick.width - 16
            x: 8; y: 8
            spacing: 6

            Repeater {
                model: msgModel
                delegate: Item {
                    width: col.width
                    // twardy „timestamp” tej pozycji
                    property double ts: model.ts
                    // czy to jest najnowszy wpis
                    property bool isNewest: index === 0

                    Text {
                        id: txt
                        width: parent.width
                        textFormat: Text.RichText
                        wrapMode: Text.WordWrap
                        text: model.html
                        color: clrText
                        opacity: parent.isNewest && (root.now - parent.ts) < root.freshnessMs ? 1.0 : 0.55
                        font.family: "Consolas"
                        font.pixelSize: 12
                        //textInteractionFlags: Qt.TextBrowserInteraction   // klikalne linki + selekcja
                        onLinkActivated: (link) => Qt.openUrlExternally(link)
                    }
                    height: txt.implicitHeight
                }
            }
        }
    }
}
