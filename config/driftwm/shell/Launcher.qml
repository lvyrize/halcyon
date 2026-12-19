pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the launcher (Super+R) searches: apps, open windows, a calculator and system actions.
// Apps you open often float to the top; the counts live in launches.json.
Singleton {
    id: root
    property string calc: ""         // qalc's answer to calcFor
    property string calcFor: ""
    property string _pending: ""

    // [title, icon, words to match, action, needs the whole word]
    readonly property var actions: allActions.filter(a => (a[3] !== "walls" || !Ui.plain)
                                                         && (a[3] !== "guide" || !Ui.hypr || Ui.canSwitch)
                                                         && (a[3] !== "serp" || Ui.serpSwitch !== ""))
    readonly property var allActions: [
        ["Lock", "lock", "lock screen", "lock", false],
        ["Suspend", "moon", "suspend sleep", "suspend", false],
        ["Log out", "log-out", "log out logout exit quit", "logout", true],
        ["Restart", "rotate-ccw", "restart reboot", "reboot", true],
        ["Shut down", "power", "shut down shutdown power off poweroff", "poweroff", true],
        ["Wallpapers", "image", "wallpapers background", "walls", false],
        ["Settings", "settings", "settings preferences theme colors", "settings", false],
        ["Clipboard", "clipboard", "clipboard history paste", "clip", false],
        ["Notifications", "bell", "notifications", "ntf", false],
        ["System", "activity", "system cpu memory bluetooth", "sys", false],
        ["Welcome guide", "keyboard", "keys keybinds shortcuts help guide welcome", "guide", false],
        ["Switch to serpantinum", "panel-top", "serpantinum shell switch bar", "serp", false]
    ]

    function quote(a) { return "'" + String(a).replace(/'/g, "'\\''") + "'" }
    function iconFor(name) { return name ? Quickshell.iconPath(name, true) : "" }
    // an open window's app: its real icon and its proper name
    function appIcon(appId) { const e = DesktopEntries.heuristicLookup(appId); return e ? iconFor(e.icon) : "" }
    function appName(appId) { const e = DesktopEntries.heuristicLookup(appId); return e ? e.name : Spots.pretty(appId) }

    function looksLikeMath(q) {
        if (q.startsWith("=")) return q.length > 1
        if (/^(sqrt|sin|cos|tan|log|ln|abs|round)\(/.test(q)) return true
        return /^[\d(.\-+]/.test(q) && /\d/.test(q) && (/[+\-*\/^×÷%(]/.test(q.slice(1)) || / (to|in) /.test(q))
    }

    function score(q, text, base) {
        const t = (text || "").toLowerCase()
        if (!t) return 0
        if (t === q) return base + 40
        if (t.startsWith(q)) return base + 30
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return base + 20
        if (t.includes(q)) return base + 10
        return 0
    }
    function fuzzy(q, t) {
        t = (t || "").toLowerCase()
        let i = 0
        for (let c = 0; c < t.length && i < q.length; c++) if (t[c] === q[i]) i++
        return i === q.length
    }

    // the result list for a query; each row is { kind, key, title, sub, icon, appIcon, score }
    function search(text) {
        const q = text.trim().toLowerCase()
        const out = []
        const used = Ui.cfg.smartSort ? counts.counts || {} : {}

        if (q === "") {
            // nothing typed: the apps you use most, then everything open
            const top = Object.keys(used).sort((a, b) => used[b] - used[a]).slice(0, 5)
            for (const id of top) {
                const e = DesktopEntries.byId(id)
                if (e && !e.noDisplay) out.push(appRow(e, 0))
            }
            for (const w of Spots._wins.slice(0, 6 - out.length)) out.push(winRow(w, 0))
            return out
        }

        if (looksLikeMath(q)) {
            const expr = q.startsWith("=") ? q.slice(1) : q
            out.push({ kind: "calc", key: calcFor === expr ? calc : "", title: calcFor === expr && calc !== "" ? calc : "…",
                       sub: expr + " · Enter copies the answer", icon: "calculator", appIcon: "", score: 1000 })
            if (calcFor !== expr) { _pending = expr; calcTimer.restart() }
        }

        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue
            const s = appScore(q, e)
            if (s) out.push(appRow(e, s + Math.min(20, (used[e.id] || 0) * 2)))
        }
        for (const w of Spots._wins) {
            const s = Math.max(score(q, Spots.pretty(w.app_id), 45), score(q, w.title, 25), score(q, w.app_id, 20))
            if (s) out.push(winRow(w, s))
        }
        for (const a of actions) {
            const hit = a[4] ? (q.length >= 4 && a[2].split(" ").some(w => w.startsWith(q)))
                             : (q.length >= 2 && a[2].split(" ").some(w => w.startsWith(q)))
            if (hit) out.push({ kind: "act", key: a[3], title: a[0], sub: "System", icon: a[1], appIcon: "", score: a[4] ? 40 : 55 })
        }
        out.sort((a, b) => b.score - a.score)
        // last: look it up on the web (Settings → Launcher)
        const web = webUrl(text.trim())
        if (web) out.push({ kind: "web", key: web, title: "Search the web", sub: text.trim(), icon: "search", appIcon: "", score: 0 })
        return out.slice(0, 40)
    }

    readonly property var engines: ({ duckduckgo: "https://duckduckgo.com/?q=", google: "https://www.google.com/search?q=",
                                      brave: "https://search.brave.com/search?q=", startpage: "https://www.startpage.com/do/search?q=" })
    function webUrl(t) { const e = engines[Ui.cfg.webSearch]; return e && t.length > 1 ? e + encodeURIComponent(t) : "" }
    // the terminal from Settings, and how it runs a command
    function term(cmd, hold) {
        const t = (Ui.cfg.terminal || "kitty").trim()
        const flag = /^(gnome-terminal|kgx|ptyxis)/.test(t) ? "--" : "-e"
        return hold && /^kitty/.test(t) ? t + " --hold sh -c " + quote(cmd)
             : t + " " + flag + " sh -c " + quote(hold ? cmd + "; printf '\\nPress Enter to close'; read _" : cmd)
    }

    function appScore(q, e) {
        let s = score(q, e.name, 60)
        if (!s) s = Math.max(score(q, e.genericName, 30), score(q, (e.keywords || []).join(" "), 25), score(q, e.id, 20))
        if (!s && q.length > 2 && fuzzy(q, e.name)) s = 15
        return s
    }
    // every app that matches, best first (the full-screen launcher's grid)
    function apps(text) {
        const q = text.trim().toLowerCase()
        const used = Ui.cfg.smartSort ? counts.counts || {} : {}
        const out = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue
            if (!q) { out.push({ e: e, s: 0 }); continue }
            const s = appScore(q, e)
            if (s) out.push({ e: e, s: s + Math.min(20, (used[e.id] || 0) * 2) })
        }
        if (q) out.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
        else out.sort((a, b) => a.e.name.localeCompare(b.e.name))
        return out.map(x => x.e)
    }

    function appRow(e, s) {
        return { kind: "app", key: e.id, title: e.name, sub: e.comment || e.genericName || "",
                 icon: "app-window", appIcon: iconFor(e.icon), score: s }
    }
    function winRow(w, s) {
        const e = DesktopEntries.heuristicLookup(w.app_id)
        const n = Spots.numOf(w)
        return { kind: "win", key: String(w.id), title: e ? e.name : Spots.pretty(w.app_id),
                 sub: [n ? "Super+" + n : "Open", w.suspended ? "asleep" : "", w.title].filter(s => s).join(" · "),
                 icon: "app-window", appIcon: e ? iconFor(e.icon) : "", score: s }
    }

    // open an app from its desktop entry, and count it so it floats up next time
    function launch(e) {
        if (!e) return false
        const c = Object.assign({}, counts.counts || {})
        c[e.id] = (c[e.id] || 0) + 1
        counts.counts = c
        let cmd = e.command.map(quote).join(" ")
        if (e.runInTerminal) cmd = term(cmd, false)
        if (e.workingDirectory) cmd = "cd " + quote(e.workingDirectory) + " && " + cmd
        // through the compositor, so the app gets the session's environment (not the shell's software renderer)
        Ui.exec(cmd)
        return true
    }
    // open an app by the id its windows have (Super+number on a pinned app that isn't running)
    function openApp(appId) { return launch(DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId)) }
    function usage(id) { return (counts.counts || {})[id] || 0 }

    function run(r) {
        if (!r) return
        if (r.kind === "app") {
            launch(DesktopEntries.byId(r.key))
            Ui.panel = ""
        } else if (r.kind === "win") {
            Ui.panel = ""
            const w = Spots._wins.find(x => String(x.id) === r.key)
            if (w) Spots.show(w)
        } else if (r.kind === "calc") {
            if (r.key !== "") Quickshell.execDetached(["wl-copy", "--", r.key])
            Ui.panel = ""
        } else if (r.kind === "act") {
            const a = r.key
            if (["lock", "suspend", "logout", "reboot", "poweroff"].includes(a)) Ui.power(a)
            else if (a === "walls") { Ui.panel = ""; Quickshell.execDetached([Quickshell.shellDir + "/bin/walls-toggle.sh"]) }
            else if (a === "serp") Ui.toSerpantinum()
            else if (a === "guide") { Ui.panel = ""; Quickshell.execDetached([Quickshell.shellDir + "/bin/welcome.sh"]) }
            else Ui.panel = a
        }
    }

    Timer { id: calcTimer; interval: 120; onTriggered: { qalc.expr = root._pending; qalc.running = true } }
    Process {
        id: qalc
        property string expr: ""
        command: ["qalc", "-t", "--", expr]
        stdout: StdioCollector {
            onStreamFinished: {
                const a = text.trim().split("\n").pop().trim()
                root.calc = a
                root.calcFor = qalc.expr
            }
        }
    }

    FileView {
        path: Quickshell.shellDir + "/launches.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: counts
            property var counts: ({})
        }
    }
}
