import QtQuick

// One desktop widget's frosted card.
Rectangle {
    default property alias content: box.data
    width: 260
    implicitHeight: box.childrenRect.height + 36
    radius: 22
    color: Theme.island
    border.width: 1
    border.color: Theme.c(0.08)
    Item { id: box; x: 18; y: 18; width: parent.width - 36 }
}
