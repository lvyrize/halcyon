import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth in the System panel: on/off, your devices (click to connect or disconnect),
// and "Find devices" to pair a new one.
Card {
    id: bc
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: !!(adapter && adapter.enabled)
    readonly property bool finding: !!(adapter && adapter.discovering)
    readonly property var devices: {
        const all = Bluetooth.devices.values
        const mine = all.filter(d => d.paired || d.connected)
            .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
        // while searching, nearby devices that have a real name
        const near = finding ? all.filter(d => !d.paired && !d.connected && d.deviceName && d.deviceName !== d.address) : []
        return mine.concat(near).slice(0, 7)
    }
    Component.onDestruction: if (finding) adapter.discovering = false

    function glyph(d) {
        const i = d.icon || ""
        if (i.includes("headset") || i.includes("headphone")) return "headphones"
        if (i.includes("gaming")) return "gamepad-2"
        if (i.includes("mouse")) return "mouse"
        if (i.includes("keyboard")) return "keyboard"
        if (i.includes("phone")) return "smartphone"
        if (i.includes("audio")) return "speaker"
        return "bluetooth"
    }

    visible: adapter !== null
    Toggle {
        text: "Bluetooth"
        on: bc.on
        onToggled: v => { if (bc.adapter) bc.adapter.enabled = v }
    }
    Repeater {
        model: bc.on ? bc.devices : []
        Rectangle {
            id: dv
            required property var modelData
            readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                                         || modelData.state === BluetoothDeviceState.Disconnecting
            property bool wantConnect: false
            width: parent.width
            height: 32
            radius: 10
            color: dma.containsMouse ? Theme.c(0.07) : Theme.c(0)
            Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
            // a new device: connect as soon as pairing is done
            Connections {
                target: dv.modelData
                function onPairedChanged() { if (dv.modelData.paired && dv.wantConnect) { dv.wantConnect = false; dv.modelData.connect() } }
            }
            Icon { x: 6; name: bc.glyph(dv.modelData); size: 14; opacity: dv.modelData.connected ? 1 : 0.5; anchors.verticalCenter: parent.verticalCenter }
            T {
                x: 30
                width: parent.width - 30 - stLabel.width - 16
                anchors.verticalCenter: parent.verticalCenter
                text: dv.modelData.name
                dim: !dv.modelData.connected
            }
            T {
                id: stLabel
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                small: true
                dim: true
                text: dv.busy ? "…"
                    : dv.modelData.connected ? (dv.modelData.batteryAvailable ? Math.round(dv.modelData.battery * 100) + "%" : "Connected")
                    : !dv.modelData.paired ? (dma.containsMouse ? "Pair" : "New")
                    : dma.containsMouse ? "Connect" : ""
            }
            MouseArea {
                id: dma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const d = dv.modelData
                    if (dv.busy) return
                    if (d.connected) d.disconnect()
                    else if (!d.paired) { d.trusted = true; dv.wantConnect = true; d.pair() }
                    else d.connect()
                }
            }
        }
    }
    Item {
        visible: bc.on
        width: parent.width
        height: 26
        T {
            visible: !bc.finding && bc.devices.length === 0
            anchors.verticalCenter: parent.verticalCenter
            x: 2; dim: true; small: true
            text: "No devices yet"
        }
        SidePill {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            icon: "search"
            text: bc.finding ? "Searching…" : "Find devices"
            on: bc.finding
            onClicked: if (bc.adapter) bc.adapter.discovering = !bc.finding
        }
    }
}
