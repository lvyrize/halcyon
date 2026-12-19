import QtQuick

// A sidebar entry: a tab, a group that opens to show its tabs, or a dividing line ("sep").
Column {
    id: n
    property var entry
    property string page
    property string expanded
    signal picked(string id)
    signal toggled(string id)
    readonly property bool sep: entry === "sep"
    readonly property bool group: !sep && !!entry.sub
    readonly property bool open: group && expanded === entry.id
    readonly property bool on: !sep && !group && page === entry.id

    Item {
        visible: n.sep
        width: n.width; height: 17
        Rectangle { x: 10; width: parent.width - 20; height: 1; anchors.verticalCenter: parent.verticalCenter; color: Theme.c(0.08) }
    }
    SNavRow {
        visible: !n.sep
        width: n.width
        gy: n.y
        icon: n.sep ? "" : n.entry.icon
        text: n.sep ? "" : n.entry.name
        on: n.on
        chevron: n.group ? (n.open ? 1 : 0) : -1
        onClicked: n.group ? n.toggled(n.entry.id) : n.picked(n.entry.id)
    }
    // the group's tabs, sliding open
    Item {
        id: drawer
        visible: n.group
        width: n.width
        height: n.open ? subCol.implicitHeight + 3 : 0
        clip: true
        Behavior on height { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Column {
            id: subCol
            y: 3
            x: 18; width: parent.width - 18
            spacing: 3
            Repeater {
                model: n.group ? n.entry.sub : []
                SNavRow {
                    required property var modelData
                    width: subCol.width
                    gx: subCol.x
                    gy: n.y + drawer.y + subCol.y + y
                    icon: modelData.icon; text: modelData.name
                    on: n.page === modelData.id
                    onClicked: n.picked(modelData.id)
                }
            }
        }
    }
}
