import QtQuick

// Output or input: which device (click the name to switch), its volume and mute.
Card {
    id: c
    property string kind: "Output"
    property var node: null           // the device in use
    property var nodes: []            // every device of this kind
    property real value: 0
    property bool muted: false
    property string icon: "volume-2"
    property string mutedIcon: "volume-x"
    property bool open: false
    signal moved(real v)
    signal muteToggled()
    signal picked(var node)

    readonly property bool choice: nodes.length > 1

    Item {
        width: parent.width
        height: 22
        T { dim: true; small: true; text: c.kind; anchors.verticalCenter: parent.verticalCenter }
        // the device's name; a chevron when there is more than one to pick from
        Rectangle {
            id: pick
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width - 60, devName.implicitWidth + (chev.visible ? 16 : 0) + 16)
            height: 22
            radius: 8
            color: (c.open || pma.containsMouse) && c.choice ? Theme.c(0.08) : Theme.c(0)
            Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
            Row {
                id: nameRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 8
                spacing: 4
                T {
                    id: devName
                    width: Math.min(implicitWidth, pick.width - 16 - (chev.visible ? 16 : 0))
                    small: true
                    text: c.node ? (c.node.description || c.node.nickname || c.node.name) : "None"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Icon {
                    id: chev
                    visible: c.choice
                    name: "chevron-right"
                    size: 12
                    opacity: 0.6
                    rotation: c.open ? -90 : 90
                    Behavior on rotation { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.OutCubic } }
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: pma
                anchors.fill: parent
                enabled: c.choice
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: c.open = !c.open
            }
        }
    }
    Item {
        width: parent.width
        height: 22
        // the icon mutes
        Rectangle {
            width: 22; height: 22; radius: 7
            anchors.verticalCenter: parent.verticalCenter
            color: c.muted ? Theme.c(0.12) : mma.containsMouse ? Theme.c(0.08) : Theme.c(0)
            Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
            Icon { anchors.centerIn: parent; name: c.muted ? c.mutedIcon : c.icon; size: 14 }
            MouseArea { id: mma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.muteToggled() }
        }
        Slide {
            wheel: false
            x: 30
            width: parent.width - 30 - 38
            anchors.verticalCenter: parent.verticalCenter
            value: c.muted ? 0 : c.value
            onMoved: v => c.moved(v)
        }
        T {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: c.muted ? "Off" : Math.round(c.value * 100) + "%"
            dim: c.muted
            small: true
            font.features: { "tnum": 1 }
        }
    }
    DevicePick {
        nodes: c.nodes
        current: c.node
        open: c.open && c.choice
        onPicked: n => { c.picked(n); c.open = false }
    }
}
