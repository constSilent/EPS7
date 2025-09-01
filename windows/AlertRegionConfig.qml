import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    property var main
    anchors.fill: parent

    property var region: ({x1:0,y1:0,x2:0,y2:0})

    function loadRegion() {
        region = AlertBridge.getAlertRegion()
        x1Label.text = region.x1
        y1Label.text = region.y1
        x2Label.text = region.x2
        y2Label.text = region.y2
        monitorBox.currentIndex = AlertBridge.getAlertMonitor()
    }

    Component.onCompleted: loadRegion()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Monitor"
                color: main.clrText
                Layout.alignment: Qt.AlignVCenter
            }

            ComboBox {
                id: monitorBox
                Layout.minimumWidth: 150
                Layout.maximumWidth: 300
                model: AlertBridge.getScreenNames()
                currentIndex: AlertBridge.getAlertMonitor()
                onActivated: {
                    AlertBridge.setAlertMonitor(currentIndex)
                    loadRegion()
                }
            }
        }



        RowLayout {
            Layout.fillWidth: true
            Button {
                text: "Select Region"
                onClicked: { AlertBridge.showAlertRegion(); refreshTimer.start() }
                background: Rectangle {
                    radius: 10
                    border.color: main.clrBorder
                    border.width: 1
                    color: parent.pressed
                        ? Qt.rgba(59/255, 209/255, 198/255, 0.30)
                        : parent.hovered
                            ? Qt.rgba(59/255, 209/255, 198/255, 0.20)
                            : Qt.rgba(59/255, 209/255, 198/255, 0.10)
                }
                contentItem: Label {
                    text: qsTr("Select Region")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            Item { Layout.fillWidth: true }
        }

        GroupBox {
            title: "Current Region"
            Layout.fillWidth: true
            padding: 12
            ColumnLayout {
                anchors.fill: parent
                spacing: 4
                RowLayout { Label { text: "x1"; color: main.clrText; Layout.fillWidth: true } Label { id: x1Label; color: main.clrText } }
                RowLayout { Label { text: "y1"; color: main.clrText; Layout.fillWidth: true } Label { id: y1Label; color: main.clrText } }
                RowLayout { Label { text: "x2"; color: main.clrText; Layout.fillWidth: true } Label { id: x2Label; color: main.clrText } }
                RowLayout { Label { text: "y2"; color: main.clrText; Layout.fillWidth: true } Label { id: y2Label; color: main.clrText } }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Button {
                text: "Close"
                onClicked: main.closePane()
                background: Rectangle {
                    radius: 10
                    border.color: main.clrBorder
                    border.width: 1
                    color: parent.pressed
                        ? Qt.rgba(59/255, 209/255, 198/255, 0.30)
                        : parent.hovered
                            ? Qt.rgba(59/255, 209/255, 198/255, 0.20)
                            : Qt.rgba(59/255, 209/255, 198/255, 0.10)
                }
                contentItem: Label {
                    text: qsTr("Close")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    Shortcut {
        sequence: Qt.Key_F11
        onActivated: { AlertBridge.showAlertRegion(); refreshTimer.start() }
    }

    Timer {
        id: refreshTimer
        interval: 500
        running: false
        repeat: false
        onTriggered: loadRegion()
    }
}
