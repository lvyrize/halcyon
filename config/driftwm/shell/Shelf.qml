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
    property bool open: false            // the wide panel is out (not just the rail)
    property bool pinned: false          // stays out until you close it
    property bool byKey: false           // opened from the keyboard (Super+D): takes the keyboard
    property int tab: 0                  // index into tabs
    // [icon, name, key]: the rail's tabs, top to bottom
    readonly property var tabs: [["map", "Map", "map"], ["sticky-note", "Note", "note"], ["timer", "Timer", "timer"],
                                 ["calculator", "Calc", "calc"], ["cpu", "System", "system"]]
    function toggle() { open = !open }
    // bring it out at an edge (left, right, top, bottom); wide = with the panel open
    signal outAt(string side, bool wide)
    function openTab(key) {
        const i = tabs.findIndex(t => t[2] === key)
        tab = Math.max(0, i)
        open = true
    }

    // ---- calculator (qalc) ----
    property string expr: ""
    property string answer: ""           // live result of expr
    property var history: []             // [{ e, r }], newest first
    function calc(e) { expr = e; if (e.trim() === "") { answer = ""; return } calcT.restart() }
    function commit() {
        if (expr.trim() === "" || answer === "") return
        history = [{ e: expr, r: answer }].concat(history.filter(h => h.e !== expr)).slice(0, 12)
        expr = answer; answer = ""
    }
    Timer { id: calcT; interval: 90; onTriggered: { qalc.command = ["qalc", "-t", "-s", "decimal comma off", root.expr]; qalc.running = true } }
    Process {
        id: qalc
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim().split("\n").pop() || ""
                root.answer = /error|warning/i.test(t) || t === root.expr.trim() ? "" : t
            }
        }
    }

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
