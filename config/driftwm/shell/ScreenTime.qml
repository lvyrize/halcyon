pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screen time: every 10 seconds the focused app gets 10 more, unless you've been away for two
// minutes. Kept per day for two weeks in ~/.local/state/driftwood/screentime.json, which the
// Welcome page in Settings reads.
Singleton {
    id: root
    readonly property string path: Quickshell.env("HOME") + "/.local/state/driftwood/screentime.json"
    property var days: ({})
    property bool dirty: false
    function today() { return Qt.formatDate(new Date(), "yyyy-MM-dd") }

    FileView {
        id: f
        path: root.path
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.days = JSON.parse(text()) } catch (e) { root.days = {} } }
    }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/driftwood"])

    IdleMonitor { id: idle; timeout: 120; enabled: Ui.cfg.screenTime; respectInhibitors: true }
    Timer {
        interval: 10000; repeat: true
        running: Ui.cfg.screenTime
        onTriggered: {
            if (idle.isIdle) return
            const w = Spots._wins.find(w => w.id === Spots._focus)
            if (!w || !w.app_id) return
            const d = today(), day = root.days[d] || {}
            day[w.app_id] = (day[w.app_id] || 0) + 10
            root.days[d] = day
            root.dirty = true
        }
    }
    Timer {
        interval: 60000; repeat: true
        running: root.dirty
        onTriggered: {
            const keep = Object.keys(root.days).sort().slice(-14), out = {}
            for (const k of keep) out[k] = root.days[k]
            root.days = out
            f.setText(JSON.stringify(out))
            root.dirty = false
        }
    }
}
