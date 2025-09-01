// components/ping/LinksPanel.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material

Item {
    id: root
    anchors.fill: parent

    // Styl & kolory
    Material.theme: Material.Dark
    property color clrCard:   "#121a22"
    property color clrBorder: "#1f2a33"
    property color clrPanel:  "#0e141a"
    property color clrText:   "#cfe7f1"
    property color clrAccent: "#3bd1c6"

    // Stan
    property string currentServer: "MAIN"
    ListModel { id: linkModel }

    function reloadFromDb() {
        let arr = []
        try { arr = settings.getMumbleLinks(currentServer) || [] } catch(e) { arr = [] }
        linkModel.clear()
        for (let i=0;i<arr.length;i++) {
            const e = arr[i]
            if (e && e.name && e.url) linkModel.append({ "name": e.name, "url": e.url })
        }
    }

    function saveToDb() {
        const arr = []
        for (let i=0;i<linkModel.count;i++) {
            const it = linkModel.get(i)
            if (it && it.name && it.url) arr.push({ "name": it.name.trim(), "url": it.url.trim() })
        }
        settings.setMumbleLinks(currentServer, arr)
    }

    Component.onCompleted: reloadFromDb()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Header: tytuł + przełącznik serwera + akcje
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Mumble Links"
                font.bold: true
                font.pixelSize: 16
                color: clrText
            }

            Rectangle { width: 1; height: 22; color: clrBorder }

            Button {
                id: srvToggle
                text: currentServer === "MAIN" ? "MAIN" : "MIRROR"
                ToolTip.visible: hovered
                ToolTip.text: currentServer === "MAIN" ? "Przełącz na MIRROR" : "Przełącz na MAIN"
                onClicked: {
                    currentServer = (currentServer === "MAIN" ? "MIRROR" : "MAIN")
                    reloadFromDb()
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "transparent" }

            Button {
                text: "Przeładuj"
                onClicked: reloadFromDb()
            }
            Button {
                text: "Zapisz"
                onClicked: saveToDb()
            }
        }

        // Lista edytowalna
        Frame {
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 8
            background: Rectangle { radius: 8; color: clrPanel; border.color: clrBorder; border.width: 1 }

            ListView {
                id: list
                anchors.fill: parent
                model: linkModel
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 8 }

                property int selected: -1

                delegate: Rectangle {
                    width: list.width - 16
                    height: 36
                    x: 8
                    radius: 6
                    color: index === list.selected ? "#17222c" : "#121822"
                    border.color: clrBorder
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 6

                        TextField {
                            id: tfName
                            Layout.fillWidth: true
                            placeholderText: "Name"
                            text: model.name
                            onEditingFinished: linkModel.set(index, { "name": text, "url": tfUrl.text })
                        }
                        TextField {
                            id: tfUrl
                            Layout.fillWidth: true
                            placeholderText: "mumble://..."
                            text: model.url
                            onEditingFinished: linkModel.set(index, { "name": tfName.text, "url": text })
                        }

                        // UP / DOWN
                        Button {
                            text: "↑"
                            width: 36
                            onClicked: {
                                if (index > 0) {
                                    const a = linkModel.get(index)
                                    const b = linkModel.get(index-1)
                                    linkModel.set(index-1, a)
                                    linkModel.set(index, b)
                                    list.selected = index-1
                                }
                            }
                        }
                        Button {
                            text: "↓"
                            width: 36
                            onClicked: {
                                if (index < linkModel.count-1) {
                                    const a = linkModel.get(index)
                                    const b = linkModel.get(index+1)
                                    linkModel.set(index+1, a)
                                    linkModel.set(index, b)
                                    list.selected = index+1
                                }
                            }
                        }

                        // REMOVE
                        Button {
                            text: "✕"
                            width: 36
                            onClicked: {
                                linkModel.remove(index)
                                if (list.selected >= linkModel.count) list.selected = linkModel.count - 1
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: list.selected = index
                    }
                }
            }
        }

        // Dodaj nowy link
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Button {
                text: "Dodaj pusty"
                onClicked: {
                    linkModel.append({ "name": "", "url": "" })
                    const i = linkModel.count - 1
                    list.selected = i
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: "transparent" }
            Button {
                text: "Zapisz"
                onClicked: saveToDb()
            }
        }
    }
}
