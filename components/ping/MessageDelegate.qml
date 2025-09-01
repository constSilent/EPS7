// components/ping/MessageDelegate.qml
import QtQuick

Item {
    id: root
    // wejście z LogView
    required property string htmlText
    required property real   ts
    required property real   now
    required property int    freshnessMs
    required property bool   isNewest

    // styl
    property real  freshOpacity: 1.0
    property real  dimOpacity:   0.55
    property color textColor:    "#cfe7f1"
    property int   vPad: 2

    width: parent ? parent.width : 400
    implicitHeight: line.implicitHeight + vPad * 2   // ← KLUCZOWE

    Text {
        id: line
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: vPad
        text: root.htmlText
        textFormat: Text.RichText
        wrapMode: Text.WordWrap
        color: root.textColor
        opacity: (root.isNewest && (root.now - root.ts) < root.freshnessMs)
                 ? root.freshOpacity : root.dimOpacity
        font.family: "Consolas"
        font.pixelSize: 12
    }
}
