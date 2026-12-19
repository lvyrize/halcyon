import QtQuick

// The open dropdown's list, drawn over the whole card so nothing clips it. Long lists
// (fonts) scroll and get a filter box.
Item {
    id: m
    readonly property Item at: SetUi.menuAt
    readonly property bool open: at !== null
    property string filter: ""
    onOpenChanged: filter = ""
    readonly property var items: SetUi.menuOptions.filter(o => !filter || String(o[0]).toLowerCase().includes(filter.toLowerCase()))
    readonly property bool long: SetUi.menuOptions.length > 10

    // where the button is, in this item's coordinates
    readonly property point pos: open ? at.mapToItem(m, 0, 0) : Qt.point(0, 0)
    readonly property real listH: Math.min(items.length, 8) * 34 + 8 + (long ? 42 : 0)
    readonly property bool below: !open || pos.y + at.height + listH + 12 < height

    Rectangle {
        id: box
        visible: opacity > 0
        opacity: m.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
        width: m.open ? Math.max(m.at.width, 200) : 200
        height: m.listH
        x: m.open ? Math.min(m.pos.x + m.at.width - width, m.width - width - 12) : 0
        y: m.below ? m.pos.y + (m.open ? m.at.height : 0) + 6 : m.pos.y - height - 6
        radius: 16
        color: Theme.ink
        border.width: 1; border.color: Theme.c(0.14)
        MouseArea { anchors.fill: parent }

        Rectangle {
            id: filt
            visible: m.long
            x: 6; y: 6; width: parent.width - 12; height: 34; radius: 12
            color: Theme.c(0.05)
            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 13; opacity: 0.6 }
            TextInput {
                id: fi
                x: 30; width: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                text: m.filter; onTextChanged: m.filter = text
                color: Theme.cream; font.family: Theme.font; font.pixelSize: 13; clip: true
                Keys.onEscapePressed: SetUi.closeMenu()
                Keys.onReturnPressed: if (m.items.length) SetUi.picked(m.items[0][1])
            }
        }
        Connections {
            target: m
            function onOpenChanged() {
                if (!m.open) return
                if (m.long) fi.forceActiveFocus()
                lv.positionViewAtIndex(Math.max(0, m.items.findIndex(o => o[1] === SetUi.menuValue)), ListView.Center)
            }
        }

        ListView {
            id: lv
            x: 4; y: m.long ? 44 : 4
            width: parent.width - 8; height: parent.height - y - 4
            clip: true
            model: m.items
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: it
                required property var modelData
                readonly property bool on: modelData[1] === SetUi.menuValue
                width: lv.width; height: 34; radius: 12
                color: on ? Theme.c(0.10) : im.containsMouse ? Theme.c(0.06) : "transparent"
                T { x: 12; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; text: it.modelData[0]; bold: it.on
                    font.family: SetUi.menuFonts ? it.modelData[1] : Theme.font; elide: Text.ElideRight }
                Icon { visible: it.on; name: "check"; size: 13; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter }
                MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SetUi.picked(it.modelData[1]) }
            }
        }
    }
}
