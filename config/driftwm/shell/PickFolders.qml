import QtQuick

// The picker's folder list: pick one to show (or to move the wallpaper into), or make a new one.
Rectangle {
    id: m
    property var folders: []          // [[name, count]]
    property string current: ""
    property bool moving: false       // true: picking where the wallpaper goes
    property bool open: false
    signal picked(string name)
    width: 240
    height: col.implicitHeight + 16
    radius: 18
    color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.78)
    border.width: 1
    border.color: Theme.c(0.14)
    z: 300
    opacity: open ? 1 : 0
    visible: opacity > 0
    scale: open ? 1 : 0.96
    Behavior on opacity { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    onOpenChanged: if (open) fresh.text = ""

    Column {
        id: col
        x: 8; y: 8
        width: parent.width - 16
        spacing: 2
        Repeater {
            model: (m.moving ? [] : [["", -1]]).concat(m.folders)
            Rectangle {
                required property var modelData
                readonly property bool on: !m.moving && modelData[0] === m.current
                width: col.width; height: 34; radius: 11
                color: on ? Theme.c(0.14) : rm.containsMouse ? Theme.c(0.07) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 14; name: modelData[0] ? "folder" : "layout-grid" }
                T { x: 34; width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter; text: modelData[0] || "All" }
                T { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                    visible: modelData[1] >= 0; text: modelData[1]; dim: true; small: true }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m.picked(modelData[0]) }
            }
        }
        // a new folder
        Rectangle {
            width: col.width; height: 34; radius: 11
            color: fresh.activeFocus ? Theme.c(0.08) : "transparent"
            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 14; name: "plus"; opacity: 0.7 }
            TextInput {
                id: fresh
                x: 34; width: parent.width - 44
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.cream
                font.family: Theme.font; font.pixelSize: 13
                renderType: Text.QtRendering
                clip: true
                validator: RegularExpressionValidator { regularExpression: /[^\/.][^\/]*/ }
                Keys.onReturnPressed: if (text.trim()) m.picked(text.trim())
                Keys.onEnterPressed: if (text.trim()) m.picked(text.trim())
                Keys.onEscapePressed: m.open = false
                T { visible: !fresh.text; text: "New folder"; dim: true; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
