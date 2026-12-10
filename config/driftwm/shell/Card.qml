import QtQuick

Rectangle {
    id: c
    default property alias content: col.data
    property int pad: 12
    width: parent ? parent.width : 0
    implicitHeight: col.implicitHeight + 22
    radius: 14
    color: Theme.c(0.05)
    border.width: 1
    border.color: Theme.c(0.06)
    Column {
        id: col
        x: c.pad
        y: 11
        width: c.width - c.pad * 2
        spacing: 6
    }
}
