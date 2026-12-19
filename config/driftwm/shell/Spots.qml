pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Numbers for your apps, like a taskbar: Super+1 to 9 goes to that app wherever its window is
// on the canvas, and centres it. Every open app gets the lowest free number while it runs;
// Super+Shift+number pins the app you're in to that number for good (pins.json), and then
// Super+number opens it when it isn't running.
// Also follows driftwm's camera and zoom, for the zoom-out labels and Super+Tab.
// On Hyprland (Settings → Windows) the windows come from hyprctl instead, put in the same
// shape (centre, Y up) with the "camera" on the middle of the screen, so Alt+Tab, the
// launcher and the screenshot tool work the same; zoom and the overview don't apply there.
Singleton {
    id: root
    property string current: ""        // the number of the app you're in
    property bool fullscreen: false    // a game or video is fullscreen
    // where the view is: the canvas point at the middle of the screen (Y up), and the zoom
    property real camX: 0
    property real camY: 0
    property real zoom: 1
    property var _wins: []
    property string _wkey: ""

    // app_id -> number: pinned ones (kept) and the ones open apps borrow while they run
    readonly property var pins: home.pins || {}
    property var _auto: ({})
    property var nums: ({})
    // the number Super+N takes you to it with: its app's number on driftwm, its workspace (1-9) on Hyprland
    function numOf(w) {
        if (!w) return ""
        if (Ui.hypr) return w.workspace >= 1 && w.workspace <= 9 ? w.workspace : ""
        return nums[w.app_id] || ""
    }
    function appAt(n) { return Object.keys(nums).find(a => nums[a] === n) || "" }
    function winsOf(app) { return _wins.filter(w => !w.is_widget && w.app_id === app).sort((a, b) => a.id - b.id) }

    // a short message in the dock (pinned, nothing here, opening…)
    property var note: null
    signal said()
    function say(n, app, text) { note = { n: n, app: app ? pretty(app) : "", text: text }; said() }

    function renumber() {
        const p = pins
        const open = []
        for (const w of _wins.slice().sort((a, b) => a.id - b.id))
            if (!w.is_widget && w.app_id && !open.includes(w.app_id)) open.push(w.app_id)
        const auto = {}
        const taken = Object.values(p)
        // an app keeps the number it had while it stays open
        for (const a of open)
            if (!p[a] && _auto[a] && !taken.includes(_auto[a])) { auto[a] = _auto[a]; taken.push(_auto[a]) }
        for (const a of open) {
            if (p[a] || auto[a]) continue
            for (let i = 1; i <= 9; i++) if (!taken.includes(String(i))) { auto[a] = String(i); taken.push(String(i)); break }
        }
        _auto = auto
        const n = Object.assign({}, auto, p)
        if (JSON.stringify(n) !== JSON.stringify(nums)) nums = n
        const f = _wins.find(w => w.id === _focus)
        const c = f ? numOf(f) : ""
        if (c !== current) current = c
    }

    // Super+Tab: zoom out to see everything, then click a window or press Super+Tab again
    property bool overview: false
    property var _ov: null             // where you were: { x, y, focus }
    property bool _ovOut: false        // the zoom-out has started
    property int _ovFull: -1           // the fullscreen window you zoomed out from

    // Hyprland's overview (Overview.qml): open it, or ask it to zoom back in
    property bool hyprOv: false
    signal ovClose()
    function toggleOverview() {
        if (Ui.hypr) { if (hyprOv) ovClose(); else hyprOv = true; return }
        if (overview && _ov) {
            const o = _ov
            overview = false
            // back to a game that was fullscreen: fullscreen again instead of the old camera
            const refull = o.focus >= 0 && o.focus === _ovFull
            _ovFull = -1
            Quickshell.execDetached(["sh", "-c",
                'driftwm msg zoom 1 >/dev/null 2>&1; [ "$1" -ge 0 ] && driftwm msg focus --id "$1" >/dev/null 2>&1\n' +
                'if [ "$4" = 1 ]; then driftwm msg action toggle-fullscreen; else driftwm msg camera "$2" "$3"; fi >/dev/null 2>&1; exit 0',
                "sh", String(o.focus), String(o.x), String(o.y), refull ? "1" : "0"])
        } else if (zoom < 0.9) {
            Quickshell.execDetached(["driftwm", "msg", "zoom", "1"])
        } else {
            _ov = { x: camX, y: camY, focus: _focus }
            _ovFull = _full.includes(_focus) ? _focus : -1
            _ovOut = false
            _ovPick = null
            overview = true
            Quickshell.execDetached(["driftwm", "msg", "action", "zoom-to-fit"])
        }
    }

    function parse(line) {
        let s
        try { const j = JSON.parse(line); s = (j.Ok || j).State } catch (e) { return }
        if (!s) return
        if (s.camera[0] !== camX || s.camera[1] !== camY) { camX = s.camera[0]; camY = s.camera[1] }
        if (s.zoom !== zoom) zoom = s.zoom
        const full = (s.fullscreen || []).map(x => typeof x === "object" ? x.id : x)
        // driftwm leaves a fullscreen window out of `windows` (and so out of focus): put it back,
        // where it last was, so Alt+Tab, numbers and the overview still know it
        const fsWins = (s.fullscreen || []).filter(x => typeof x === "object" && !s.windows.some(w => w.id === x.id)).map(x => {
            const old = _wins.find(w => w.id === x.id)
            return { id: x.id, app_id: x.app_id || "", title: x.title || "", pid: x.pid, is_focused: false, is_widget: false,
                     suspended: false, mode: "Fullscreen", position: old ? old.position : [0, 0], size: old ? old.size : [0, 0] }
        })
        let f = s.windows.find(w => w.is_focused)
        if (!f && fsWins.length) { f = fsWins[0]; f.is_focused = true }
        const windows = s.windows.concat(fsWins)
        const fid = f ? f.id : -1
        // driftwm drops a fullscreen game out of fullscreen when another window takes focus
        // (Alt+Tab, Super+N, a notification). Remember it, and put it back when you return.
        const now = Date.now()
        for (const id of _full) if (!full.includes(id) && id !== _ovFull) _left[id] = now
        for (const k of Object.keys(_left)) {
            if (now - _left[k] > 1000) delete _left[k]                        // you left fullscreen yourself
            else if (fid !== +k) { markFull(+k, windows); delete _left[k] }   // another window took over
        }
        _full = full
        if (fid >= 0 && !overview && !full.includes(fid) && takeFull(f))
            Quickshell.execDetached(["driftwm", "msg", "action", "toggle-fullscreen"])
        const fs = _full.length > 0
        if (fs !== fullscreen) fullscreen = fs
        _focus = fid
        if (f && _mru[0] !== f.id) _mru = [f.id].concat(_mru.filter(i => i !== f.id))
        if (overview) {
            // Zoomed out, driftwm focuses a window as soon as you press on it: a drag then moves
            // it, a click flies to it on release. So only note the press here and wait for the
            // zoom to come back.
            if (zoom < 0.9) _ovOut = true
            if (_ovOut && f && _ov && f.id !== _ov.focus && (!_ovPick || _ovPick.id !== f.id))
                _ovPick = { id: f.id, at: f.position.join(",") }
            if (_ovOut && zoom >= 0.9) {
                overview = false
                if (_ovFull >= 0 && fid === _ovFull)                           // back on the game: fullscreen again
                    Quickshell.execDetached(["driftwm", "msg", "action", "toggle-fullscreen"])
                else {
                    if (_ovFull >= 0) markFull(_ovFull, windows)              // went elsewhere: later
                    // a click (not a drag) on a window: centre it under the dock
                    if (f && _ovPick && _ovPick.id === f.id && _ovPick.at === f.position.join(",")) centre(f)
                }
                _ovFull = -1
                _ovPick = null
            }
        }
        // ids and titles too, so the launcher's window list stays current
        const key = windows.map(w => w.id + "@" + w.app_id + "@" + w.position.join(",") + "@" + w.size.join(",") + "@" + w.title + "@" + w.suspended).join(";")
        if (key !== _wkey) { _wkey = key; _wins = windows }
        renumber()
        // new windows: checked a moment later, once they have their real size and spot
        const first = _known === null
        if (first) _known = {}
        for (const w of windows) {
            if (!first && !(w.id in _known) && !w.suspended && !w.is_widget) {
                _newQ.push(w.id)
                // big from the start (a size rule): move it now, not after the wait. Not a
                // notification, though: some open big for a moment and then shrink.
                if (isBig(w) && !isPopup(w) && w.title) unstack(w.id)
            }
            _known[w.id] = true
        }
        if (_newQ.length) placeTimer.restart()
    }

    // ---- where a new app opens ----
    // driftwm opens every new window in the middle of the view (window_placement = "center").
    // A small one (a tool, a dialog) stays there, on top of what you're doing. A big one, or a
    // game, would cover the app you're in, so it moves into the nearest free space beside it
    // (left or right first, so nothing docks above you and peeks in behind the dock) and the
    // view flies to it. Notifications and other small windows (under ~45% of the screen either
    // way) are never moved, even from a game.
    property var _known: null        // ids seen so far (null until the first update)
    property var _newQ: []
    readonly property real _started: Date.now()
    Timer { id: placeTimer; interval: 450; onTriggered: { const q = root._newQ; root._newQ = []; for (const id of q) root.unstack(id) } }
    readonly property var _scr: Quickshell.screens.length ? Quickshell.screens[0] : null
    function isGame(w) {
        return /^steam_app_|^org\.vinegarhq\.Sober$|^gamescope$|\.exe$|^minecraft|^net\.minecraft|^factorio$|^genshin/i.test(w.app_id || "")
    }
    function isBig(w) {
        const sw = _scr ? _scr.width : 1920, sh = _scr ? _scr.height : 1080
        return w.size[0] > 0.72 * sw || w.size[1] > 0.8 * sh
    }
    // a toast, popup or notification (Steam's "friend joined" toasts, a game's own little
    // windows): never moved aside, whatever app it comes from
    function isPopup(w) {
        if (/notif|toast|popup|tooltip|overlay/i.test((w.title || "") + " " + (w.app_id || ""))) return true
        const sw = _scr ? _scr.width : 1920, sh = _scr ? _scr.height : 1080
        return w.size[0] < 0.45 * sw || w.size[1] < 0.45 * sh
    }

    function _rect(w) {
        return { l: w.position[0] - w.size[0] / 2, r: w.position[0] + w.size[0] / 2,
                 b: w.position[1] - w.size[1] / 2, t: w.position[1] + w.size[1] / 2 }
    }
    function _hit(a, b, g) { return a.l < b.r + g && a.r > b.l - g && a.b < b.t + g && a.t > b.b - g }
    function unstack(id) {
        const w = _wins.find(x => x.id === id)
        // not at login (restored apps go back to their own spots), not over a fullscreen game
        if (!w || w.suspended || w.is_widget || _full.length || overview || Date.now() - _started < 20000) return
        if (isPopup(w)) return                       // small or a notification: stays where it opened
        if (!isBig(w) && !isGame(w)) return          // medium (a tool, a dialog): stays in the middle, on top
        const area = w.size[0] * w.size[1]
        const others = _wins.filter(o => o.id !== w.id && !o.is_widget && !(o.suspended && o.app_id === w.app_id))
        const me = _rect(w)
        // a dialog sitting on its own app's window is meant to be there
        const blocked = others.some(o => _hit(me, _rect(o), 0) && !(o.pid === w.pid && area < 0.7 * o.size[0] * o.size[1]))
        if (!blocked) return
        const g = 8, W = w.size[0], H = w.size[1]
        const spots = []
        for (const o of others) {
            const r = _rect(o)
            spots.push([r.r + g + W / 2, r.t - H / 2], [r.l - g - W / 2, r.t - H / 2],     // right, left (tops lined up)
                       [r.l + W / 2, r.t + g + H / 2], [r.l + W / 2, r.b - g - H / 2])     // above, below (left edges lined up)
        }
        const free = c => {
            const m = { l: c[0] - W / 2, r: c[0] + W / 2, b: c[1] - H / 2, t: c[1] + H / 2 }
            return !others.some(o => _hit(m, _rect(o), g - 1))
        }
        // above/below only when nothing is free to the sides (index 2 and 3 of each group)
        const d = (c, i) => (c[0] - w.position[0]) ** 2 + (c[1] - w.position[1]) ** 2 + (i % 4 >= 2 ? 1e12 : 0)
        const best = spots.map((c, i) => [c, d(c, i)]).filter(p => free(p[0])).sort((a, b) => a[1] - b[1]).map(p => p[0])[0]
        if (!best) return
        const x = Math.round(best[0]), y = Math.round(best[1])
        Quickshell.execDetached(["sh", "-c",
            'driftwm msg move --id "$1" "$2" "$3" >/dev/null 2>&1; driftwm msg camera "$2" "$4" >/dev/null 2>&1; exit 0',
            "sh", String(id), String(x), String(y), String(y + lift)])
    }

    property int _focus: -1
    property var _full: []           // ids of fullscreen windows
    // windows that were fullscreen when you left them: { id: app_id }, kept in a file so a
    // shell reload doesn't forget them (the app_id guards against reused ids next session)
    function markFull(id, ws) {
        const w = ws.find(w => w.id === id)
        const m = Object.assign({}, mem.wasFull); m[id] = w ? w.app_id : ""
        mem.wasFull = m
    }
    function isWasFull(w) { return !!w && (String(w.id) in mem.wasFull) && (mem.wasFull[w.id] === "" || mem.wasFull[w.id] === w.app_id) }
    function takeFull(w) {
        if (!w || !(String(w.id) in mem.wasFull)) return false
        const ok = isWasFull(w)
        const m = Object.assign({}, mem.wasFull); delete m[w.id]
        mem.wasFull = m
        return ok
    }
    property var _left: ({})         // id -> when it just left fullscreen (why: decided on the next update)
    property var _ovPick: null       // zoomed out: the window you pressed on, and where it was
    property var _mru: []            // window ids, most recently used first

    // open windows, most recently used first (for Alt+Tab)
    function recent() {
        const live = _wins.filter(w => !w.is_widget)
        const seen = _mru.map(id => live.find(w => w.id === id)).filter(w => w)
        return seen.concat(live.filter(w => !_mru.includes(w.id)))
    }
    // a window's centre sits this far below the camera when it's centred under the dock
    readonly property int lift: Math.round(Theme.barHeight / 2)

    // Super+number: go to that app and centre it. Again: its next window. Pinned but not
    // running: open it.
    function go(n) {
        const app = appAt(n)
        if (!app) { say(n, "", "Nothing on " + n + " yet. Super+Shift+" + n + " pins the app you're in."); return }
        const ws = winsOf(app)
        if (!ws.length) {
            say(n, app, Launcher.openApp(app) ? "Opening…" : "Can't find this app to open it")
            return
        }
        const i = ws.findIndex(w => w.id === _focus)
        let t
        if (i >= 0) t = ws[(i + 1) % ws.length]
        else t = _mru.map(id => ws.find(w => w.id === id)).find(w => w) || ws[0]
        show(t)
    }
    // Super+scroll: on driftwm the next or previous number that has an app, round and round
    function step(d) {
        // Hyprland: the next workspace, empty or not, 1 to 9 like Super+number
        if (Ui.hypr) { const n = Math.max(1, Math.min(9, (activeWs || 1) + d)); if (n !== activeWs) workspace(n); return }
        const used = [1, 2, 3, 4, 5, 6, 7, 8, 9].filter(n => appAt(n))
        if (!used.length) return
        const here = +numOf(_wins.find(w => w.id === _focus)) || 0
        let k = used.indexOf(here)
        k = k < 0 ? (d > 0 ? 0 : used.length - 1) : (k + d + used.length) % used.length
        go(used[k])
    }
    function show(w) {
        if (Ui.hypr) {                      // Hyprland goes to the window's workspace itself
            Ui.hdsp('hl.dsp.focus({ window = "address:' + w.address + '" })', "focuswindow address:" + w.address)
            return
        }
        // a fullscreen window (or one about to be again, see parse) needs no camera: a camera
        // move would take it out of fullscreen
        if (overview) {                     // left the overview some other way
            overview = false
            if (_ovFull >= 0 && _ovFull !== w.id) markFull(_ovFull, _wins)
            else if (_ovFull === w.id) markFull(w.id, _wins)
            _ovFull = -1
        }
        const full = _full.includes(w.id) || isWasFull(w)
        Quickshell.execDetached(["sh", "-c",
            'driftwm msg zoom 1 >/dev/null 2>&1\n' +
            '[ "$4" = 1 ] && driftwm msg relaunch --id "$1" >/dev/null 2>&1\n' +
            'driftwm msg focus --id "$1" >/dev/null 2>&1\n' +
            '[ "$5" = 1 ] || driftwm msg camera "$2" "$3" >/dev/null 2>&1\n' +
            'exit 0',
            "sh", String(w.id), String(w.position[0]), String(w.position[1] + lift),
            w.suspended ? "1" : "0", full ? "1" : "0"])
    }
    // centre a window under the dock, without touching zoom or focus
    function centre(w) {
        if (Ui.hypr || _full.includes(w.id)) return
        Quickshell.execDetached(["driftwm", "msg", "camera", String(w.position[0]), String(w.position[1] + lift)])
    }
    // a notification was clicked: go to the app that sent it
    function focusApp(names) {
        const keys = names.filter(s => s).map(s => String(s).toLowerCase())
        const byName = Object.keys(root.names).filter(id => keys.includes(root.names[id].toLowerCase()))
        const ids = keys.concat(byName.map(s => s.toLowerCase()))
        if (!ids.length) return false
        const ws = recent()
        const id = w => (w.app_id || "").toLowerCase()
        const w = ws.find(w => ids.includes(id(w)))
               || ws.find(w => id(w) !== "" && ids.some(k => k.length > 2 && (id(w).includes(k) || k.includes(id(w)))))
        if (!w) return false
        show(w)
        return true
    }

    // Super+Shift+number: pin the app you're in to that number (again: unpin it)
    function pin(n) {
        const f = _wins.find(w => w.id === _focus)
        if (!f || f.is_widget) return
        const p = Object.assign({}, pins)
        if (p[f.app_id] === n) {
            delete p[f.app_id]
            home.pins = p
            renumber()
            say(n, f.app_id, "Unpinned")
            return
        }
        for (const a of Object.keys(p)) if (p[a] === n) delete p[a]
        p[f.app_id] = n
        home.pins = p
        renumber()
        say(n, f.app_id, "Pinned to " + n)
    }

    FileView {
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/driftwm-shell-fullscreen.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: mem
            property var wasFull: ({})
        }
    }

    FileView {
        path: Quickshell.shellDir + "/pins.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        onLoaded: root.renumber()
        JsonAdapter {
            id: home
            property var pins: ({})    // app_id -> "1".."9"
        }
    }

    readonly property var names: ({ "zen": "Zen", "vesktop": "Discord", "org.vinegarhq.Sober": "Roblox", "com.anthropic.Claude": "Claude",
                                    "kitty": "Kitty", "steam": "Steam", "vex": "Vex" })
    function pretty(id) { return names[id] || (id.split(".").pop().charAt(0).toUpperCase() + id.split(".").pop().slice(1)) }

    Process {
        id: sub
        running: !Ui.hypr
        command: ["driftwm", "msg", "--json", "subscribe"]
        stdout: SplitParser { onRead: line => root.parse(line) }
        onExited: if (!Ui.hypr) again.start()
    }
    Timer { id: again; interval: 3000; onTriggered: sub.running = true }

    // ---- Hyprland ----
    property var workspaces: []       // workspaces with windows on them, and the one you're on
    // straight from Hyprland's event socket, so the dock's workspace pill moves at once
    readonly property int activeWs: Ui.hypr && Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0
    function workspace(n) { Ui.hdsp("hl.dsp.focus({ workspace = " + Number(n) + " })", "workspace " + Number(n)) }
    // any event (a window opened, closed, moved, got focus, a workspace changed): read the
    // windows again, a moment later so a burst of events is one read
    Connections {
        target: Ui.hypr ? Hyprland : null
        function onRawEvent(e) { if (!hyprRead.running) hyprT.restart() }
    }
    Timer { id: hyprT; interval: 60; onTriggered: hyprRead.running = true }
    Process {
        id: hyprRead
        running: Ui.hypr
        command: ["sh", "-c", 'printf \'{"c":\'; hyprctl -j clients; printf \',"m":\'; hyprctl -j monitors; printf "}"']
        stdout: StdioCollector { onStreamFinished: root.takeHypr(text) }
    }
    function takeHypr(text) {
        let j
        try { j = JSON.parse(text) } catch (e) { return }
        const mon = (j.m || []).find(m => m.focused) || (j.m || [])[0]
        if (!mon) return
        // the "camera" sits on the middle of the focused screen; Y goes up, like driftwm's canvas
        const cx = mon.x + mon.width / 2, cy = -(mon.y + mon.height / 2)
        if (cx !== camX || cy !== camY) { camX = cx; camY = cy }
        if (zoom !== 1) zoom = 1
        const shown = (j.m || []).map(m => m.activeWorkspace ? m.activeWorkspace.id : 0)
        const aw = mon.activeWorkspace ? mon.activeWorkspace.id : 0
        const used = [...new Set((j.c || []).map(c => c.workspace ? c.workspace.id : 0).concat([aw]))].filter(k => k > 0).sort((a, b) => a - b)
        if (used.join() !== workspaces.join()) workspaces = used
        const windows = (j.c || []).filter(c => c.mapped !== false && !c.hidden && (c.class || c.initialClass))
            .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
            .map(c => ({ id: parseInt(c.address, 16), address: c.address, app_id: c.class || c.initialClass,
                         title: c.title || "", pid: c.pid, is_focused: c.focusHistoryID === 0, is_widget: false,
                         suspended: false, mode: c.fullscreen ? "Fullscreen" : c.floating ? "Floating" : "Normal",
                         workspace: c.workspace ? c.workspace.id : 0,
                         onScreen: !!c.workspace && shown.includes(c.workspace.id),
                         position: [c.at[0] + c.size[0] / 2, -(c.at[1] + c.size[1] / 2)], size: c.size }))
        const f = windows.find(w => w.is_focused)
        const fs = !!f && f.mode === "Fullscreen"
        if (fs !== fullscreen) fullscreen = fs
        _focus = f ? f.id : -1
        _mru = windows.map(w => w.id)                 // Hyprland keeps the order for us
        const key = windows.map(w => w.id + "@" + w.app_id + "@" + w.position.join(",") + "@" + w.size.join(",") + "@" + w.title + "@" + w.workspace).join(";")
        if (key !== _wkey) { _wkey = key; _wins = windows }
        renumber()
    }
}
