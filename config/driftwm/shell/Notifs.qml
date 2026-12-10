pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root
    property bool dnd: false
    property var times: ({})
    property real now: Date.now()
    readonly property var model: server.trackedNotifications
    readonly property int count: server.trackedNotifications.values.length
    signal arrived(var n)

    function ago(n) {
        if (!n) return ""; const t = times[n.id]; if (!t) return "Now"
        const m = Math.floor((now - t) / 60000)
        return m < 1 ? "Now" : m < 60 ? m + "m ago" : Math.floor(m / 60) + "h ago"
    }
    function clear() { for (const n of server.trackedNotifications.values.slice()) n.dismiss() }
    // clicking a notification: let the app open what it's about (a chat, a download),
    // and bring its window up, wherever it is
    function open(n) {
        if (!n) return
        const names = [n.desktopEntry, n.appName]
        const a = n.actions.find(a => a.identifier === "default")
        if (a) a.invoke()
        Spots.focusApp(names)
        if (!a && n.tracked) n.dismiss()
    }

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true
            root.times[n.id] = Date.now()
            if (!root.dnd) root.arrived(n)
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }
}
