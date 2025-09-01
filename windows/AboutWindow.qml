import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    property var main
    anchors.fill: parent

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10
        
        Label { text: "EVE Ping Scanner version  7.0.0    -    Luna aka DEV RAGE!"; font.pixelSize: 18; font.bold: true; color: main.clrAccent }
        Label {
            property string repoUrl: "https://github.com/Kickunio/evepingscanner"
            textFormat: Text.RichText
            text:
                "Ping Scanner and Alert System for EVE Online<br>" +
                "Is a lightweight windowed application written in Python using PySide6 & QtQuick.<br>" +
                "The program listens on a local HTTP port, displays incoming pings,<br>" +
                "allows quick connections to Mumble servers, and can detect hostile ships<br>" +
                "within a selected screen region.<br><br>" +
                "<a href=\"" + repoUrl+ "\">Open repository on GitHub</a>"
            wrapMode: Text.WordWrap
            color: main.clrText
            onLinkActivated: function(link) { Qt.openUrlExternally(link) }
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            Item { Layout.fillWidth: true }
            Button {
                text: "Zamknij"
                onClicked: main.closePane()
                background: Rectangle { radius: 10; color: Qt.rgba(59/255,209/255,198/255,0.10); border.color: main.clrBorder; border.width: 1 }
                contentItem: Label { text: "Close"; color: main.clrText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            }
        }
    }
}
