pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The shelf: a panel that slides out of any screen edge when you rest the pointer there and
// point at its peek tab (or Super+D, from the left). A map of the whole canvas to fly around, a note that saves itself, and a
// focus timer that keeps going while the shelf is away. The top-left corner zooms out over
// everything, like Super+Tab.
Singleton {
    id: root
    property bool open: false
    property bool pinned: false          // stays out until you close it
    property int tab: 0                  // 0 map, 1 notes, 2 timer
    function toggle() { open = !open }

    // ---- focus timer ----
    property int total: 25 * 60          // seconds
    property int left: total
    property bool running: false
    property real _end: 0
    readonly property string clock: fmt(left)
    function fmt(s) { const m = Math.floor(s / 60); return (m < 10 ? "0" : "") + m + ":" + String(s % 60).padStart(2, "0") }
    function setMinutes(m) { running = false; total = m * 60; left = total }
    function add(m) {
        total = Math.max(60, total + m * 60)
        left = Math.max(running ? 1 : 60, left + m * 60)
        if (running) _end = Date.now() + left * 1000
    }
    function start() { if (left <= 0) left = total; _end = Date.now() + left * 1000; running = true }
    function pause() { running = false }
    function reset() { running = false; left = total }
    Timer {
        interval: 250
        repeat: true
        running: root.running
        onTriggered: {
            root.left = Math.max(0, Math.ceil((root._end - Date.now()) / 1000))
            if (root.left === 0) {
                root.running = false
                Quickshell.execDetached(["sh", "-c",
                    'notify-send -a Shelf -i timer "Time\'s up" "$1 minutes are over." ; ' +
                    'paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null; exit 0',
                    "sh", String(Math.round(root.total / 60))])
                root.left = root.total
            }
        }
    }

    // ---- the note ----
    readonly property string notePath: Quickshell.env("HOME") + "/.local/share/driftwm-shell/note.txt"
    property string note: ""
    property bool saved: true
    function setNote(t) { if (t === note) return; note = t; saved = false; saver.restart() }
    Timer { id: saver; interval: 700; onTriggered: { file.setText(root.note); root.saved = true } }
    FileView {
        id: file
        path: root.notePath
        printErrors: false
        onLoaded: root.note = text()
    }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.local/share/driftwm-shell"])
}
