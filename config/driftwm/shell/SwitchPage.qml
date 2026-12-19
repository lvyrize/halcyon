import QtQuick
import Quickshell.Widgets

// The Alt+Tab row: app icons, most recent first, with the picked one's name under it.
FocusScope {
    id: sp
    width: parent ? parent.width : 0
    implicitHeight: col.implicitHeight
    focus: true
    Component.onCompleted: Qt.callLater(() => sp.forceActiveFocus())

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) { Switcher.step(1); e.accepted = true }
        else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) { Switcher.step(-1); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { Switcher.commit(); e.accepted = true }
        else if (e.key === Qt.Key_Escape) { Switcher.cancel(); e.accepted = true }
    }
    Keys.onReleased: e => {
        if (e.key === Qt.Key_Alt || e.key === Qt.Key_Meta || e.key === Qt.Key_Super_L || e.key === Qt.Key_Super_R) {
            Switcher.commit(); e.accepted = true
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: 8
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Repeater {
                model: Switcher.list
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Switcher.sel
                    readonly property string spot: Spots.numOf(modelData)
                    width: 58; height: 58
                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: cell.on ? Theme.c(0.12) : cma.containsMouse ? Theme.c(0.06) : Theme.c(0)
                        Behavior on color { ColorAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
                    }
                    IconImage {
                        id: ic
                        anchors.centerIn: parent
                        implicitSize: 34
                        source: Launcher.appIcon(cell.modelData.app_id)
                        asynchronous: true
                        scale: cell.on ? 1.08 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                    }
                    Avatar {
                        visible: ic.source == ""
                        anchors.centerIn: parent
                        size: 34
                        square: true
                        label: Spots.pretty(cell.modelData.app_id)
                    }
                    // its Super+number
                    Rectangle {
                        visible: cell.spot !== ""
                        x: parent.width - width - 5; y: 5
                        width: 15; height: 15; radius: 7.5
                        color: cell.on ? Theme.accent : Theme.c(0.16)
                        Text {
                            anchors.centerIn: parent
                            text: cell.spot
                            color: cell.on ? Theme.accentText : Theme.cream
                            font.family: Theme.font; font.pixelSize: 9; font.weight: Font.Bold
                            renderType: Text.QtRendering
                        }
                    }
                    MouseArea {
                        id: cma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: Switcher.sel = cell.index
                        onClicked: { Switcher.sel = cell.index; Switcher.commit() }
                    }
                }
            }
        }
        Column {
            width: parent.width
            spacing: 2
            T {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                bold: true
                text: Switcher.cur ? Launcher.appName(Switcher.cur.app_id) : ""
            }
            T {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                small: true
                dim: true
                text: Switcher.cur ? Switcher.cur.title : ""
            }
        }
    }
}
