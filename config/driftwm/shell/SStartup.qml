import QtQuick
import Quickshell

// Settings → Apps → Startup: what opens when you log in (~/.config/autostart), and Add.
SGroup {
    id: g
    Item {
        width: parent.width; height: 52
        Rectangle {
            x: 14; width: 30; height: 30; radius: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.c(0.065)
            Icon { anchors.centerIn: parent; name: "rocket"; size: 15; opacity: 0.9 }
        }
        T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Startup" }
        SPill {
            id: add
            anchors.right: parent.right; anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            icon: "plus"; text: "Add"
            onClicked: SetUi.menuAt === add ? SetUi.closeMenu()
                : SetUi.menu(add, SetUi.apps.filter(a => !SetUi.startup.some(s => s[0].endsWith("/" + a[1]))).map(a => [a[0], a[1]]), "", id => SetUi.addStartup(id))
        }
    }
    Repeater {
        model: SetUi.startup
        Item {
            id: s
            required property var modelData
            width: g.width; height: 48
            Rectangle { x: 58; width: parent.width - 74; height: 1; color: Theme.c(0.06) }
            T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: s.modelData[1]; width: parent.width - 200 }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                SSwitch { anchors.verticalCenter: parent.verticalCenter
                          spec: ({ get: () => s.modelData[2], set: v => SetUi.setStartup(s.modelData[0], v) }) }
                SPill { icon: "x"; height: 28; anchors.verticalCenter: parent.verticalCenter; onClicked: SetUi.removeStartup(s.modelData[0]) }
            }
        }
    }
}
