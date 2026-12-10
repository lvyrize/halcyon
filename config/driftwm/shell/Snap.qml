pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The capture tool (Super+Shift+S). It freezes the screen first, so what you wanted is still
// there while you pick it. Photo: drag an area or click a window, and it's copied and saved.
// Video: pick the same way and it records until you press Super+Shift+S again (or Stop in the dock).
Singleton {
    id: root
    property bool open: false
    property string mode: "photo"        // photo | video
    property string tool: "shot"         // what a photo does: shot | edit | text | qr | colour
    property bool sound: false           // record the computer's sound too
    property bool recording: false
    property real recStart: 0
    property string recFile: ""
    property var wins: []                // windows on screen when it froze: { x, y, w, h, title, app }
    property int stamp: 0
    readonly property string freeze: Quickshell.env("HOME") + "/.cache/driftwm-shell/freeze.png"
    readonly property string sh: Quickshell.shellDir + "/bin/shot.sh"

    // Super+Shift+S: open the tool, or stop the recording
    function begin() {
        if (recording) { stop(); return }
        if (open) { open = false; return }
        if (Ui.panel !== "") Ui.panel = ""
        wins = onScreen()
        tool = "shot"
        freezer.running = true
    }
    function cancel() { open = false }

    // where each window is on the screen now (canvas is Y up, the camera is the middle)
    function onScreen() {
        const s = Quickshell.screens[0]
        const W = s ? s.width : 1920, H = s ? s.height : 1080, z = Spots.zoom
        const out = []
        for (const w of Spots.recent()) {
            if (w.onScreen === false) continue      // Hyprland: on another workspace
            const x = W / 2 + (w.position[0] - w.size[0] / 2 - Spots.camX) * z
            const y = H / 2 - (w.position[1] + w.size[1] / 2 - Spots.camY) * z
            const r = { x: Math.round(x), y: Math.round(y), w: Math.round(w.size[0] * z), h: Math.round(w.size[1] * z),
                        app: Spots.names[w.app_id] || Launcher.appName(w.app_id) }
            if (r.x + r.w > 0 && r.y + r.h > 0 && r.x < W && r.y < H) out.push(r)
        }
        return out
    }

    // a part of the screen, in screen points; scale = image pixels per point.
    // What happens to it depends on the tool: saved, drawn on, its text or QR code copied.
    function photo(r, scale) {
        open = false
        const k = scale || 1
        Quickshell.execDetached([sh, tool === "shot" ? "crop" : tool, String(Math.round(r.x * k)), String(Math.round(r.y * k)),
                                 String(Math.max(1, Math.round(r.w * k))), String(Math.max(1, Math.round(r.h * k)))])
    }
    // the colour of one pixel of the frozen screen, copied as #rrggbb
    function pick(x, y) {
        open = false
        Quickshell.execDetached([sh, "colour", String(Math.round(x)), String(Math.round(y))])
    }
    function record(r) {
        open = false
        let dir = Quickshell.env("HOME") + "/Videos/Recordings"
        recFile = dir + "/Recording_" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".mp4"
        const g = Math.round(r.x) + "," + Math.round(r.y) + " " + Math.max(2, Math.round(r.w / 2) * 2) + "x" + Math.max(2, Math.round(r.h / 2) * 2)
        rec.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && exec wf-recorder -y -g "$1" -f "$2" -c libx264 -p preset=veryfast -p crf=20 $3',
                       "sh", g, recFile, sound ? "--audio" : ""]
        startRec.restart()   // after the tool has faded away, so it isn't in the first frames
    }
    function stop() { if (rec.running) rec.signal(2) }

    Timer { id: startRec; interval: 350; onTriggered: { rec.running = true; root.recStart = Date.now(); root.recording = true } }

    Process {
        id: freezer
        command: [root.sh, "freeze"]
        onExited: code => { if (code === 0) { root.stamp++; root.open = true } }
    }
    Process {
        id: rec
        onExited: {
            root.recording = false
            Quickshell.execDetached([root.sh, "done", root.recFile])
        }
    }
}
