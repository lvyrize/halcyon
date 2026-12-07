pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads driftwm's camera and windows to know which spot (bookmark) you are on
Singleton {
    id: root
    property var bookmarks: ({})
    property string current: ""
    property bool fullscreen: false    // a game or video is fullscreen
    property var used: []
    property string _wkey: ""
    property var _wins: []

    readonly property var shown: {
        const out = []
        for (const k of Object.keys(bookmarks).sort())
            if (used.indexOf(k) >= 0 || k === current) out.push(k)
        return out.length ? out : ["1"]
    }

    function near(p, b, dx, dy) { return Math.abs(p[0] - b[0]) < dx && Math.abs(p[1] - b[1]) < dy }

    function parse(line) {
        let s
        try { const j = JSON.parse(line); s = (j.Ok || j).State } catch (e) { return }
        if (!s) return
        let cur = ""
        for (const k in bookmarks) if (near(s.camera, bookmarks[k], 900, 500)) { cur = k; break }
        if (cur !== current) current = cur
        _full = (s.fullscreen || []).map(x => typeof x === "object" ? x.id : x)
        const fs = _full.length > 0
        if (fs !== fullscreen) fullscreen = fs
        const f = s.windows.find(w => w.is_focused)
        _focus = f ? f.id : -1
        if (f) { const k = spotOf(f); if (k) _lastAt[k] = f.id }
        // ids and titles too, so the launcher's window list stays current
        const key = s.windows.map(w => w.id + "@" + w.position.join(",") + "@" + w.title + "@" + w.suspended).join(";")
        if (key !== _wkey) { _wkey = key; _wins = s.windows; recount(); placeNew() }
    }

    // ---------- one app per spot, like workspaces ----------
    property int _focus: -1
    property var _full: []           // ids of fullscreen windows
    property var _lastAt: ({})       // spot -> the window you used there last
    property var _wasFull: ({})      // windows that were fullscreen when you left them
    property var _known: null        // window ids already seen (null until the first update)
    // a window's centre sits this far below the camera when it's centred under the dock
    readonly property int lift: Math.round(Theme.barHeight / 2)

    function spotOf(w) {
        for (const k in bookmarks) if (near(w.position, bookmarks[k], 1400, 800)) return k
        return ""
    }
    function winsAt(k) { return _wins.filter(w => !w.is_widget && spotOf(w) === k).sort((a, b) => a.id - b.id) }

    // Super+number: fly to the app at that spot and centre it under the dock. Pressing it again
    // while you're there switches between the apps sharing the spot. An empty spot just goes there.
    function go(k) {
        const here = winsAt(k)
        if (_focus >= 0 && _full.includes(_focus)) _wasFull[_focus] = true
        if (!here.length) { Quickshell.execDetached([Quickshell.shellDir + "/bin/go-to-spot.sh", k]); return }
        const i = here.findIndex(w => w.id === _focus)
        let t
        if (i >= 0) t = here.length > 1 && current === k ? here[(i + 1) % here.length] : here[i]
        else t = here.find(w => w.id === _lastAt[k]) || here[0]
        show(t)
    }
    function show(w) {
        const full = _full.includes(w.id)
        const refull = !full && !!_wasFull[w.id]
        delete _wasFull[w.id]
        Quickshell.execDetached(["sh", "-c",
            'driftwm msg zoom 1 >/dev/null 2>&1\n' +
            '[ "$4" = 1 ] && driftwm msg relaunch --id "$1" >/dev/null 2>&1\n' +
            'driftwm msg focus --id "$1" >/dev/null 2>&1\n' +
            '[ "$5" = 1 ] || driftwm msg camera "$2" "$3" >/dev/null 2>&1\n' +
            '[ "$6" = 1 ] && driftwm msg action toggle-fullscreen >/dev/null 2>&1\n' +
            'exit 0',
            "sh", String(w.id), String(w.position[0]), String(w.position[1] + lift),
            w.suspended ? "1" : "0", full ? "1" : "0", refull ? "1" : "0"])
    }

    // Super+Shift+number: put the focused window in the middle of that spot, and remember it,
    // so the app opens there from now on.
    function send(k) {
        const b = bookmarks[k]
        const w = _wins.find(x => x.id === _focus)
        if (!b || !w || _full.includes(w.id)) return
        Quickshell.execDetached(["driftwm", "msg", "move", "--id", String(w.id), String(b[0]), String(b[1] - lift)])
        const h = Object.assign({}, home.homes || {})
        h[w.app_id] = k
        home.homes = h
    }

    // a new window of an app that has a spot goes there; if it's the one you just opened, follow it
    function placeNew() {
        // id and app name: a window can show up for a moment before it has its app name
        const ids = _wins.map(w => w.id + ":" + w.app_id)
        if (_known === null) { _known = ids; return }
        const homes = home.homes || {}
        for (const w of _wins) {
            if (_known.includes(w.id + ":" + w.app_id) || w.is_widget || w.suspended || _full.includes(w.id)) continue
            const k = homes[w.app_id], b = k ? bookmarks[k] : null
            if (!b || spotOf(w) === k) continue
            const y = b[1] - lift
            // wait for driftwm to place it first (it would move it back), then follow it if it has focus
            Quickshell.execDetached(["sh", "-c",
                'for i in 1 2 3; do sleep 0.25; driftwm msg move --id "$1" "$2" "$3" >/dev/null 2>&1; done\n' +
                'f=$(driftwm msg --json focus 2>/dev/null | grep -o \'"id": *[0-9]*\' | grep -o \'[0-9]*$\')\n' +
                '[ "$f" = "$1" ] && driftwm msg zoom 1 >/dev/null 2>&1 && driftwm msg camera "$2" "$4" >/dev/null 2>&1\n' +
                'exit 0',
                "sh", String(w.id), String(b[0]), String(y), String(y + lift)])
        }
        _known = ids
    }

    FileView {
        path: Quickshell.shellDir + "/homes.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: home
            property var homes: ({})    // app_id -> spot
        }
    }
    function recount() {
        const u = []
        for (const k in bookmarks)
            if (_wins.some(w => near(w.position, bookmarks[k], 1400, 800))) u.push(k)
        used = u
    }
    readonly property var names: ({ "zen": "Zen", "vesktop": "Discord", "org.vinegarhq.Sober": "Roblox", "com.anthropic.Claude": "Claude",
                                    "kitty": "Kitty", "steam": "Steam", "vex": "Vex" })
    function pretty(id) { return names[id] || (id.split(".").pop().charAt(0).toUpperCase() + id.split(".").pop().slice(1)) }
    // the window sitting at a spot: { app, title }
    function at(k) {
        const b = bookmarks[k]; if (!b) return null
        let best = null, bd = 1e9
        for (const w of _wins) {
            const d = Math.abs(w.position[0] - b[0]) + Math.abs(w.position[1] - b[1])
            if (d < bd && near(w.position, b, 1400, 800)) { bd = d; best = w }
        }
        return best ? { app: pretty(best.app_id), title: best.title } : null
    }

    Process {
        id: sub
        running: true
        command: ["driftwm", "msg", "--json", "subscribe"]
        stdout: SplitParser { onRead: line => root.parse(line) }
        onExited: again.start()
    }
    Timer { id: again; interval: 3000; onTriggered: sub.running = true }

    Process {
        id: bm
        running: true
        command: ["driftwm", "msg", "--json", "bookmark"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const j = JSON.parse(text); root.bookmarks = (j.Ok || j).Bookmarks; root.recount() } catch (e) {}
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: bm.running = true }
}
