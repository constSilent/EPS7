import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    // main = główny obiekt z main.qml (kolory, closePane itp.)
    property var main

    // lokalny stan odzwierciedlający sygnały z AlertBridge
    property bool running: false
    property bool enemy: false
    property bool faction: false

    anchors.fill: parent

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ===== PRZYCISKI STERUJĄCE =====
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "Start"
                onClicked: AlertBridge.start()
                background: Rectangle {
                    radius: 10
                    border.color: main.clrBorder
                    border.width: 1
                    color: parent.pressed
                        ? Qt.rgba(59/255, 209/255, 198/255, 0.30)   // wciśnięty
                        : parent.hovered
                            ? Qt.rgba(59/255, 209/255, 198/255, 0.20) // hover
                            : Qt.rgba(59/255, 209/255, 198/255, 0.12) // normalny
                }
                contentItem: Label {
                    text: qsTr("Start")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                text: "Stop"
                onClicked: AlertBridge.stop()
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
                    text: qsTr("Stop")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                text: "Configure Alert Region"
                onClicked: main.openPane("ALERT CONFIG", "windows/AlertRegionConfig.qml")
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
                    text: qsTr("Configure Alert Region")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
}

            //Button {
            //    text: "Show Alert Region"
            //    onClicked: AlertBridge.showAlertRegion()
            //    background: Rectangle { radius: 10; color: Qt.rgba(59/255,209/255,198/255,0.10); border.color: main.clrBorder; border.width: 1 }
            //    contentItem: Label { text: "Show Alert Region"; color: main.clrText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
           // }
           
            //Button {
            //    text: "Debug"
            //    onClicked: alert_bridge.toggleVision()
            //    background: Rectangle { radius: 10; color: Qt.rgba(59/255,209/255,198/255,0.10); border.color: main.clrBorder; border.width: 1 }
             //   contentItem: Label { text: "Debug"; color: main.clrText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            //}
            //Button {
            //    text: "Toggle Faction Vision"
            //    onClicked: AlertBridge.toggleFactionVision()
            //    background: Rectangle { radius: 10; color: Qt.rgba(59/255,209/255,198/255,0.10); border.color: main.clrBorder; border.width: 1 }
            //    contentItem: Label { text: "Toggle Faction Vision"; color: main.clrText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            //}
        

        // ===== WSKAŹNIKI STATUSU =====
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label { text: "Running"; color: main.clrText }
            Rectangle { width: 12; height: 12; radius: 6; color: running ? "#00ff44" : "#ff4444"; border.color: main.clrBorder; border.width: 1 }
            Label { text: "Enemy"; color: main.clrText }
            Rectangle { width: 12; height: 12; radius: 6; color: enemy ? "#ff4444" : "#00ff44"; border.color: main.clrBorder; border.width: 1 }
            //Label { text: "Faction"; color: main.clrText }
            //Rectangle { width: 12; height: 12; radius: 6; color: faction ? "#ffcc00" : "#777777"; border.color: main.clrBorder; border.width: 1 }
            Item { Layout.fillWidth: true }

// === cooldown stepper (right of status lights) ===
RowLayout {
    id: cooldownStepperRight
    spacing: 6
    Layout.alignment: Qt.AlignVCenter

    Label { text: "Cooldown (s)"; color: main.clrText; Layout.alignment: Qt.AlignVCenter }

    Button {
        id: cdMinusR
        width: 36; height: 34
        hoverEnabled: true
        onClicked: {
            var v = Math.max(1, AlertBridge.getCooldownTimer() - 1);
            AlertBridge.setCooldownTimer(v);
            cooldownEditR.text = String(v);
        }
        background: Rectangle {
            radius: 8
            color: parent.pressed ? Qt.rgba(59/255,209/255,198/255,0.25)
                                  : parent.hovered ? Qt.rgba(59/255,209/255,198/255,0.20)
                                                   : Qt.rgba(59/255,209/255,198/255,0.12)
            border.color: main.clrBorder; border.width: 1
        }
        contentItem: Label {
            text: "−"; color: main.clrText
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 18
        }
    }

    Rectangle {
        radius: 8
        border.color: main.clrBorder; border.width: 1
        color: Qt.rgba(59/255,209/255,198/255,0.08)
        width: 96; height: 34
        RowLayout {
            anchors.fill: parent; anchors.margins: 6; spacing: 4
            TextField {
                id: cooldownEditR
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: main.clrText
                text: String(AlertBridge.getCooldownTimer())
                validator: IntValidator { bottom: 1; top: 600 }
                inputMethodHints: Qt.ImhDigitsOnly
                font.pixelSize: 15
                background: null
                onEditingFinished: {
                    var v = parseInt(text);
                    if (isNaN(v)) v = AlertBridge.getCooldownTimer();
                    v = Math.max(1, Math.min(600, v));
                    AlertBridge.setCooldownTimer(v);
                    text = String(v);
                }
            }
            Label { text: "s"; color: main.clrText; Layout.alignment: Qt.AlignVCenter }
        }
    }

    Button {
        id: cdPlusR
        width: 36; height: 34
        hoverEnabled: true
        onClicked: {
            var v = Math.min(600, AlertBridge.getCooldownTimer() + 1);
            AlertBridge.setCooldownTimer(v);
            cooldownEditR.text = String(v);
        }
        background: Rectangle {
            radius: 8
            color: parent.pressed ? Qt.rgba(59/255,209/255,198/255,0.25)
                                  : parent.hovered ? Qt.rgba(59/255,209/255,198/255,0.20)
                                                   : Qt.rgba(59/255,209/255,198/255,0.12)
            border.color: main.clrBorder; border.width: 1
        }
        contentItem: Label {
            text: "+"; color: main.clrText
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 18
        }
    }
}
        }

        // ===== LOGI =====
        // Log z przewijaniem
    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true

        // paski przewijania (działają na ScrollView)
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded } // lub AlwaysOff, jeśli nie chcesz poziomego

        // przeniosłem obramowanie na ScrollView
        background: Rectangle {
            radius: 8
            color: main.clrCard
            border.color: main.clrBorder
            border.width: 1
        }

        TextArea {
            id: logView
            width: parent.width

            readOnly: true
            color: main.clrText
            wrapMode: TextEdit.Wrap
            background: null              // tło mamy na ScrollView
            padding: 8

            // auto-scroll na dół przy dopisywaniu
            onTextChanged: cursorPosition = length
        }
    }



        // ===== DÓŁ: Wyczyść / Zamknij =====
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "Clear"
                onClicked: logView.text = ""
                background: Rectangle {
                    radius: 10
                    border.color: main.clrBorder
                    border.width: 1
                    color: parent.pressed
                        ? Qt.rgba(59/255, 209/255, 198/255, 0.30)   // wciśnięty
                        : parent.hovered
                            ? Qt.rgba(59/255, 209/255, 198/255, 0.20) // hover
                            : Qt.rgba(59/255, 209/255, 198/255, 0.12) // normalny
                }
                contentItem: Label {
                    text: qsTr("Clear")
                    color: main.clrText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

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

    // ===== POŁĄCZENIA Z MOSTKIEM =====
    Connections {
        target: AlertBridge
        function onLogMessage(msg) {
            logView.text += msg + "\n"
            logView.cursorPosition = logView.text.length
        }
        function onStatusChanged(state) {
            running = state === "running"
            if (!running) {
                enemy = false
                faction = false
            }
        }
        function onEnemyDetected() { enemy = !enemy }
        function onFactionDetected() { faction = !faction }
    }
}
