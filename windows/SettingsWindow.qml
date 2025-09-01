// evezalert/windows/SettingsWindow.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import QtMultimedia
import Qt.labs.folderlistmodel

Item {
    id: root
    anchors.fill: parent

    // przekazane z main.qml przez: paneLoader.setSource("evezalert/windows/SettingsWindow.qml", { main: root })
    property var main
    property color clrAccent: (main && main.clrAccent) ? main.clrAccent : "#3bd1c6"
    property color clrText:   (main && main.clrText)   ? main.clrText   : "white"
    property color clrBorder: (main && main.clrBorder) ? main.clrBorder : "#2a2a2a"

    property int currentIndex: 0
    property string currentServer: "MAIN"

    ListModel { id: linksModel }

    function loadLinks() {
        const arr = settings.getMumbleLinks(currentServer) || []
        linksModel.clear()
        for (let i = 0; i < arr.length; ++i)
            linksModel.append(arr[i])
        // pusty wiersz na końcu dla szybkiego dodawania
        if (linksModel.count === 0 ||
            (linksModel.get(linksModel.count-1).name || linksModel.get(linksModel.count-1).url)) {
            linksModel.append({ name: "", url: "" })
        }
    }

    function saveLinks() {
        const out = []
        for (let i = 0; i < linksModel.count; ++i) {
            const e = linksModel.get(i)
            const n = (e.name || "").trim()
            const u = (e.url  || "").trim()
            if (n && u) out.push({ name: n, url: u })
        }
        settings.setMumbleLinks(currentServer, out)
        // gwarancja pustego wiersza
        if (linksModel.count === 0 ||
            (linksModel.get(linksModel.count-1).name || linksModel.get(linksModel.count-1).url)) {
            linksModel.append({ name: "", url: "" })
        }
    }

    Component.onCompleted: { currentServer = settings.getSetting("mumble_server") || currentServer; loadLinks() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        TabBar {
            id: tabs
            Layout.fillWidth: true
            currentIndex: root.currentIndex
            onCurrentIndexChanged: root.currentIndex = currentIndex

            TabButton { text: "General" }
            TabButton { text: "Mumble Links" }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.currentIndex

            // =================== General ===================
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ScrollView {
                    anchors.fill: parent
                    contentWidth: availableWidth

                    ColumnLayout {
                        width: parent.width
                        spacing: 12

                        // --- Globalny dźwięk ---
                        GroupBox {
                            title: "Sound"
                            Layout.fillWidth: true
                            padding: 12

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 12

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: "Enable sound"
                                        color: clrText
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Switch {
                                        id: soundEnabled
                                        checked: String(settings.getSetting("sound_enabled") ?? "1").toLowerCase() in ["1","true","yes","on"]
                                        onToggled: settings.setSetting("sound_enabled", checked ? "1" : "0")
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: "Volume"
                                        color: clrText
                                        width: 90
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Slider {
                                        id: soundVolume
                                        from: 0; to: 1; stepSize: 0.01
                                        value: parseFloat(settings.getSetting("sound_volume") ?? "0.8")
                                        Layout.fillWidth: true
                                        onMoved: settings.setSetting("sound_volume", value.toFixed(2))
                                    }
                                }
                            }
                        }

                        // --- Hostile Alert Sound ---
                        GroupBox {
                            title: "Hostile Alert Sound"
                            Layout.fillWidth: true
                            padding: 12

                            // Player tylko do Test
                            MediaPlayer { id: hostileTest; audioOutput: AudioOutput {} }

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 12

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: "Enable hostile sound"
                                        color: clrText
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Switch {
                                        id: hostileEnabled
                                        checked: String(settings.getSetting("hostile_sound_enabled") ?? settings.getSetting("sound_enabled") ?? "1").toLowerCase() in ["1","true","yes","on"]
                                        onToggled: { settings.setSetting("hostile_sound_enabled", checked ? "1" : "0"); AlertBridge.setMute(!checked) }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: "Volume"
                                        color: clrText
                                        width: 90
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Slider {
                                        id: hostileVolume
                                        from: 0; to: 1; stepSize: 0.01
                                        value: parseFloat(settings.getSetting("hostile_sound_volume") ?? settings.getSetting("sound_volume") ?? "0.7")
                                        Layout.fillWidth: true
                                        onMoved: {
                                            settings.setSetting("hostile_sound_volume", value.toFixed(2));
                                            settings.setSetting("sound_volume", value.toFixed(2));
                                        }
                                    }
                                    Button {
                                        text: "Test"
                                        onClicked: {
                                            var path = settings.getSetting("hostile_sound_file") || "";
                                            hostileTest.stop();
                                            hostileTest.audioOutput.volume = hostileVolume.value;
                                            hostileTest.source = (path && path.length)
                                                ? Qt.resolvedUrl("../sounds/" + path)
                                                : Qt.resolvedUrl("../EVE-Alert-Opensource-1.0.1/evealert/sound/alarm.wav");
                                            hostileTest.play();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        text: "File"
                                        color: clrText
                                        width: 90
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    // List of available sound files
                                    ComboBox {
                                        id: hostileFile
                                        Layout.fillWidth: true
                                        model: settings.listSoundFiles()
                                        onActivated: (index) => {
                                            const selectedFilePath = hostileFile.model[index];
                                            settings.setSetting("hostile_sound_file", selectedFilePath);
                                        }
                                        Component.onCompleted: {
                                            const current = settings.getSetting("hostile_sound_file") || "";
                                            const modelList = settings.listSoundFiles();
                                            const idx = modelList.indexOf ? modelList.indexOf(current) : -1;
                                            if (idx >= 0)
                                                hostileFile.currentIndex = idx;
                                        }
                                    }
                                }
                            }
                        }

                        // --- Language ---
                        //RowLayout {
                        //    Layout.fillWidth: true
                        //    Label { text: "Language:"; color: clrText; Layout.alignment: Qt.AlignVCenter }
                        //    ComboBox {
                        //        id: langSelect
                        //        model: [ "en", "pl", "de", "fr" ]
                        //        onActivated: settings.setSetting("lang", currentText)
                        //    }
                        //}
                    }
                }
            }

            // =================== Mumble Links ===================
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    GroupBox {
                        title: "Mumble Links"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        padding: 12

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 12

                            
// Server selection for Mumble links
RowLayout {
    Layout.fillWidth: true
    spacing: 8
    Label { text: "Server"; color: clrText; width: 80; Layout.alignment: Qt.AlignVCenter }
    ComboBox {
        id: serverBox
        Layout.preferredWidth: 220
        model: (settings.getMumbleServers && settings.getMumbleServers().length) ? settings.getMumbleServers() : ["MAIN", "MIRROR"]
        onActivated: {
            currentServer = currentText
            settings.setSetting("mumble_server", currentServer)
            loadLinks()
        }
        Component.onCompleted: {
            const pref = settings.getSetting("mumble_server")
            if (pref && model && model.indexOf) {
                const i = model.indexOf(pref)
                if (i >= 0) currentIndex = i
            }
        }
    }
    Item { Layout.fillWidth: true }
}
RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                TextField {
                                    id: addName
                                    placeholderText: "Name"
                                    Layout.preferredWidth: 200
                                }
                                TextField {
                                    id: addUrl
                                    placeholderText: "mumble://..."
                                    Layout.fillWidth: true
                                }
                                Button {
                                    text: "Add"
                                    onClicked: {
                                        const n = (addName.text || "").trim()
                                        const u = (addUrl.text  || "").trim()
                                        if (n && u) {
                                            linksModel.insert(linksModel.count-1, { name: n, url: u })
                                            saveLinks()
                                            addName.text = ""
                                            addUrl.text = ""
                                        }
                                    }
                                }
                            }

                            ScrollView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                contentWidth: availableWidth

                                ListView {
                                    id: lv
                                    anchors {
                                        fill: parent
                                        topMargin: 8
                                        leftMargin: 4
                                        rightMargin: 4
                                    }
                                    model: linksModel
                                    spacing: 6
                                    clip: true

                                    delegate: RowLayout {
                                        width: lv.width
                                        spacing: 8

                                        TextField {
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: Math.max(140, 0.35 * lv.width)
                                            text: name || ""
                                            placeholderText: "Name"
                                            onEditingFinished: { name = text; saveLinks() }
                                        }
                                        TextField {
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: Math.max(200, 0.65 * lv.width)
                                            text: url || ""
                                            placeholderText: "mumble://..."
                                            onEditingFinished: { url = text; saveLinks() }
                                        }
                                        ToolButton {
                                            text: "✕"
                                            onClicked: {
                                                if (index < linksModel.count - 1) {
                                                    linksModel.remove(index)
                                                    saveLinks()
                                                } else {
                                                    name = ""; url = ""; saveLinks()
                                                }
                                            }
                                            ToolTip.visible: hovered
                                            ToolTip.text: "Remove"
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
