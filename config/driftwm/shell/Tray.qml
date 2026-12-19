import QtQuick

// Compact floating control bar used by the wallpaper picker
Rectangle {
    default property alias content: row.data
    anchors.horizontalCenter: parent.horizontalCenter
    width: row.implicitWidth + 16
    height: 46
    radius: 20
    color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.42)
    border.width: 1
    border.color: Theme.c(0.14)
    z: 200
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4
    }
}
