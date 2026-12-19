import QtQuick

// The rounded button every control is made of: optional icon, optional text.
Rectangle {
    id: p
    property string icon: ""
    property string text: ""
    property bool on: false
    property bool bold: false
    signal clicked()
    implicitWidth: Math.max(height, row.implicitWidth + (text ? 26 : 0))
    implicitHeight: 32
    width: implicitWidth; height: implicitHeight
    radius: height / 2
    color: on ? Theme.accent : ma.containsMouse ? Theme.c(0.10) : Theme.c(0.055)
    border.width: 1
    border.color: on ? Theme.accent : Theme.c(0.10)
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    scale: ma.pressed ? 0.95 : ma.containsMouse ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: Theme.dur(240); easing.type: Easing.OutCubic } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon { visible: p.icon !== ""; name: p.icon; size: 14; dark: p.on; anchors.verticalCenter: parent.verticalCenter }
        T {
            visible: p.text !== ""; text: p.text; bold: p.bold
            color: p.on ? Theme.accentText : Theme.cream
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.clicked() }
}
