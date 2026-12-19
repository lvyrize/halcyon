pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Settings window's own state: the open dropdown menu and the search text.
Singleton {
    id: root
    // the dropdown open right now: the control it hangs from, its options [[label, value]], the
    // chosen value and what to do with a pick
    property Item menuAt: null
    property var menuOptions: []
    property string menuValue: ""
    property var menuPick: null
    property bool menuFonts: false      // draw each option in itself (the font list)
    function menu(at, options, value, pick, fonts) { menuOptions = options; menuValue = value; menuPick = pick; menuFonts = !!fonts; menuAt = at }
    function closeMenu() { menuAt = null }
    function picked(v) { const f = menuPick; closeMenu(); if (f) f(v) }

    property string query: ""
    property Item navSel: null          // the chosen sidebar row, which the highlight slides to

    // ---- Apps: default apps (xdg-mime) and startup apps (~/.config/autostart) ----
    // kind: [label, the mime type asked about, every mime type set]
    readonly property var kinds: ({
        browser: ["x-scheme-handler/https", ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml", "x-scheme-handler/about", "x-scheme-handler/unknown"]],
        files: ["inode/directory", ["inode/directory"]],
        text: ["text/plain", ["text/plain", "text/markdown", "application/x-shellscript", "text/x-python", "application/json"]],
        images: ["image/png", ["image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp", "image/svg+xml", "image/avif"]],
        video: ["video/mp4", ["video/mp4", "video/webm", "video/x-matroska", "video/quicktime", "video/x-msvideo"]],
        music: ["audio/mpeg", ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/opus"]],
        pdf: ["application/pdf", ["application/pdf"]]
    })
    property var apps: []                // [[name, id, mimes]] every app with a window
    property var defaults: ({})          // kind → desktop id
    function appsFor(kind) {
        const want = kinds[kind][1]
        return apps.filter(a => want.some(m => a[2].includes(m))).map(a => [a[0], a[1]])
    }
    function setDefault(kind, id) {
        const d = Object.assign({}, defaults); d[kind] = id; defaults = d
        Quickshell.execDetached(["xdg-mime", "default", id].concat(kinds[kind][1]))
    }
    readonly property string appDirs: "/usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications ~/.local/share/flatpak/exports/share/applications"
    Process {
        running: true
        command: ["sh", "-c", 'for d in ' + root.appDirs.replace(/~/g, "$HOME") + '; do for f in "$d"/*.desktop; do [ -f "$f" ] || continue; grep -qE "^(NoDisplay|Hidden)=true" "$f" && continue; n=$(grep -m1 "^Name=" "$f" | cut -d= -f2-); m=$(grep -m1 "^MimeType=" "$f" | cut -d= -f2-); printf "%s\t%s\t%s\n" "$(basename "$f")" "$n" "$m"; done; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}
                root.apps = text.trim().split("\n").map(l => l.split("\t")).filter(p => p[1] && !seen[p[0]] && (seen[p[0]] = true))
                    .map(p => [p[1], p[0], (p[2] || "").split(";")]).sort((a, b) => a[0].localeCompare(b[0]))
            }
        }
    }
    Process {
        running: true
        command: ["sh", "-c", Object.keys(root.kinds).map(k => 'printf "' + k + '\t%s\n" "$(xdg-mime query default ' + root.kinds[k][0] + ' 2>/dev/null)"').join(";")]
        stdout: StdioCollector {
            onStreamFinished: { const d = {}; for (const l of text.trim().split("\n")) { const p = l.split("\t"); d[p[0]] = p[1] || "" } root.defaults = d }
        }
    }

    property var startup: []             // [[file, name, on]]
    function readStartup() { startupRead.running = false; startupRead.running = true }
    Process {
        id: startupRead
        running: true
        command: ["sh", "-c", 'for f in "$HOME"/.config/autostart/*.desktop; do [ -f "$f" ] || continue; n=$(grep -m1 "^Name=" "$f" | cut -d= -f2-); h=$(grep -m1 -E "^(Hidden|X-GNOME-Autostart-enabled)=" "$f"); printf "%s\t%s\t%s\n" "$f" "${n:-$(basename "$f" .desktop)}" "$h"; done']
        stdout: StdioCollector {
            onStreamFinished: root.startup = text.trim().split("\n").filter(l => l).map(l => l.split("\t"))
                .map(p => [p[0], p[1], !/(Hidden=true|enabled=false)/.test(p[2] || "")])
        }
    }
    function setStartup(file, on) {
        Quickshell.execDetached(["sh", "-c", 'f="$1"; sed -i -E "/^(Hidden|X-GNOME-Autostart-enabled)=/d" "$f"; ' + (on ? '' : 'printf "Hidden=true\n" >> "$f"; ') , "sh", file])
        startup = startup.map(s => s[0] === file ? [s[0], s[1], on] : s)
    }
    function removeStartup(file) {
        Quickshell.execDetached(["rm", "-f", file])
        startup = startup.filter(s => s[0] !== file)
    }
    function addStartup(id) {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/autostart"; for d in ' + root.appDirs.replace(/~/g, "$HOME") + '; do [ -f "$d/$1" ] && { grep -vE "^(Hidden|NoDisplay|X-GNOME-Autostart-enabled)=" "$d/$1" > "$HOME/.config/autostart/$1"; break; }; done', "sh", id])
        delay.restart()
    }
    Timer { id: delay; interval: 400; onTriggered: root.readStartup() }

    // lists some dropdowns need, read once when the window opens
    property var sounds: []          // [[name, path]]
    property var ocrLangs: [["English", "eng"]]
    readonly property var fonts: Qt.fontFamilies().filter(f => !/^(Noto Sans [A-Z]|Noto Serif [A-Z]|Noto .* (UI|Symbols|Emoji|Math|Music))/.test(f)).map(f => [f, f])
    Process {
        running: true
        command: ["sh", "-c", 'for f in /usr/share/sounds/freedesktop/stereo/*.oga /usr/share/sounds/ocean/stereo/*.oga /usr/share/sounds/oxygen/stereo/*.ogg /usr/share/sounds/*.ogg; do [ -f "$f" ] && echo "$f"; done']
        stdout: StdioCollector {
            onStreamFinished: root.sounds = text.trim().split("\n").filter(l => l).map(p => {
                const n = p.split("/").pop().replace(/\.(oga|ogg)$/, "").replace(/^Oxygen-/, "").replace(/[-_]/g, " ")
                const set = p.split("/")[4]
                return [n.charAt(0).toUpperCase() + n.slice(1) + (set === "freedesktop" ? "" : " · " + set), p]
            })
        }
    }
    Process {
        running: true
        command: ["sh", "-c", "tesseract --list-langs 2>/dev/null | tail -n +2"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = { eng: "English", tur: "Turkish", deu: "German", fra: "French", spa: "Spanish", rus: "Russian",
                                ita: "Italian", por: "Portuguese", jpn: "Japanese", chi_sim: "Chinese", kor: "Korean", ara: "Arabic", osd: "" }
                const l = text.trim().split("\n").filter(c => c && c !== "osd").map(c => [names[c] || c, c])
                if (l.length) root.ocrLangs = l
            }
        }
    }
}
