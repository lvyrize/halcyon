import QtQuick

// Round player button; `main` = the big cream play/pause
Rectangle {
    id: b
    property string icon
    property bool main: false
    signal clicked()
    width: main ? 42 : 36
    height: width
    radius: width / 2
    color: main ? (ma.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : ma.containsMouse ? Theme.c(0.12) : Theme.c(0)
    scale: ma.pressed ? 0.94 : ma.containsMouse ? 1.06 : 1
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.OutCubic } }
    Icon { anchors.centerIn: parent; name: b.icon; dark: b.main; size: b.main ? 18 : 17 }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
