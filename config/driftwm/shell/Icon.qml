import QtQuick

// Lucide icon in the theme color; dark = black version. Crossfades when it flips.
Item {
    id: i
    property string name
    property bool dark: false
    property int size: 14
    implicitWidth: size
    implicitHeight: size
    Image {
        anchors.fill: parent
        source: i.name ? Theme.iconDir + "/c/" + i.name + ".svg" : ""
        sourceSize: Qt.size(i.size, i.size)
        opacity: i.dark ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
    }
    Image {
        anchors.fill: parent
        source: i.name ? Theme.iconDir + "/k/" + i.name + ".svg" : ""
        sourceSize: Qt.size(i.size, i.size)
        opacity: i.dark ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
    }
}
