import QtQuick

// A rounded card of settings rows, serpantinum style.
Rectangle {
    id: g
    default property alias rows: col.data
    width: parent ? parent.width : 600
    height: col.implicitHeight
    visible: col.implicitHeight > 0
    radius: 18
    color: Theme.c(0.06)
    border.width: 1
    border.color: Theme.c(0.10)
    Column { id: col; width: parent.width }
}
