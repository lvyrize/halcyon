import QtQuick

// Lock, suspend, log out, restart, shut down. The last three ask for a second click.
Item {
    id: pw
    property string asking: ""
    width: parent ? parent.width : 0
    height: 44
    readonly property var acts: [
        ["lock", "lock", "Lock", false], ["suspend", "moon", "Suspend", false],
        ["logout", "log-out", "Log out", true], ["reboot", "rotate-ccw", "Restart", true],
        ["poweroff", "power", "Shut down", true]
    ]
    Timer { id: calm; interval: 3000; onTriggered: pw.asking = "" }

    Row {
        anchors.centerIn: parent
        spacing: 10
        Repeater {
            model: pw.acts
            IconBtn {
                required property var modelData
                size: 38
                icon: modelData[1]
                on: pw.asking === modelData[0]
                tip: pw.asking === modelData[0] ? "Click again to " + modelData[2].toLowerCase() : modelData[2]
                tipUp: false
                onClicked: {
                    if (modelData[3] && pw.asking !== modelData[0]) { pw.asking = modelData[0]; calm.restart(); return }
                    pw.asking = ""
                    Ui.power(modelData[0])
                }
            }
        }
    }
}
