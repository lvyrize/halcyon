import QtQuick

// Lock, suspend, log out, restart, shut down. The last three ask for a second click.
Item {
    id: pw
    property string asking: ""
    height: 64
    readonly property var acts: [
        ["lock", "lock", "Lock", false], ["suspend", "moon", "Suspend", false],
        ["logout", "log-out", "Log out", true], ["reboot", "rotate-ccw", "Restart", true],
        ["poweroff", "power", "Shut down", true]
    ]
    readonly property var cur: acts.find(a => a[0] === (hovered || asking))
    property string hovered: ""
    Timer { id: calm; interval: 3000; onTriggered: pw.asking = "" }

    T {
        anchors.horizontalCenter: parent.horizontalCenter
        text: pw.asking ? "Click again to " + pw.cur[2].toLowerCase() : pw.cur ? pw.cur[2] : ""
        small: true; dim: !pw.asking
    }
    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Repeater {
            model: pw.acts
            SPill {
                required property var modelData
                width: 38; height: 38
                icon: modelData[1]
                on: pw.asking === modelData[0]
                onClicked: {
                    if (modelData[3] && pw.asking !== modelData[0]) { pw.asking = modelData[0]; calm.restart(); return }
                    pw.asking = ""
                    Ui.power(modelData[0])
                }
                HoverHandler { onHoveredChanged: pw.hovered = hovered ? parent.modelData[0] : (pw.hovered === parent.modelData[0] ? "" : pw.hovered) }
            }
        }
    }
}
