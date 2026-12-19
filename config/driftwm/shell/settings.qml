// Settings, serpantinum style: a window with a sidebar of tabs and cards of settings.
// Its own process, like the Welcome guide: bin/settings.sh opens it (the dock's gear, Super+H)
// and it quits when closed. Every change goes straight to settings.json, which the dock
// watches, so it takes effect while you look.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property string page: Quickshell.env("SETTINGS_TAB") || "welcome"
    property string expanded: ""          // the sidebar group open right now
    property string askWm: ""             // Windows: picked, waiting for Switch
    readonly property var cfg: Ui.cfg

    function go(id) {
        const g = nav.find(n => n.sub && n.sub.some(s => s.id === id))
        expanded = g ? g.id : ""
        page = id
        SetUi.query = ""
    }
    function close() { stage.leaving = true; bye.start() }
    Timer { id: bye; interval: 300; onTriggered: Qt.quit() }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // the wallpaper, for the blurred backdrop (driftwm's picker, then common wallpaper tools)
    property string wall: ""
    Process {
        running: true
        command: ["sh", "-c", 'f=$(head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null); [ -f "$f" ] || f=$(swww query 2>/dev/null | sed -n "s/.*image: //p" | head -1); [ -f "$f" ] || f=$(hyprctl hyprpaper listactive 2>/dev/null | sed -n "s/.* = //p" | head -1); case "$f" in *.png|*.jpg|*.jpeg|*.webp|*.PNG|*.JPG) echo "$f";; esac']
        stdout: StdioCollector { onStreamFinished: root.wall = text.trim() }
    }

    Component.onCompleted: go(page)

    IpcHandler {
        target: "settings"
        function close(): void { root.close() }
        function go(tab: string): void { root.go(tab) }
    }

    // ---------------- the tabs ----------------
    // A leaf: { id, name, icon }. A group: { id, name, icon, sub: [leaves] }. "sep" draws a line.
    readonly property var nav: [
        { id: "welcome", name: "Welcome", icon: "house" },
        { id: "general-g", name: "General", icon: "settings", sub: [
            { id: "general", name: "General", icon: "settings" },
            { id: "weather", name: "Weather", icon: "cloud-sun" }
        ] },
        { id: "theme", name: "Theme", icon: "palette" },
        { id: "lock", name: "Lock screen", icon: "lock" },
        "sep",
        { id: "island-g", name: "Island", icon: "panel-top", sub: [
            { id: "island", name: "Island", icon: "panel-top" },
            { id: "music", name: "Music", icon: "music" }
        ].concat(Ui.hypr ? [{ id: "workspaces", name: "Workspaces", icon: "layout-grid" }] : []) },
        { id: "launcher", name: "Launcher", icon: "search" },
        { id: "apps", name: "Apps", icon: "rocket" },
        { id: "osd", name: "On-screen display", icon: "volume-2" },
        { id: "sounds", name: "Sounds", icon: "speaker" },
        { id: "widgets", name: "Widgets", icon: "layout-dashboard" },
        { id: "ntf", name: "Notifications", icon: "bell" },
        { id: "shot", name: "Screenshot", icon: "camera" },
        { id: "shelf", name: "Shelf", icon: "sticky-note" },
        "sep",
        { id: "idle", name: "Idle", icon: "moon" }
    ].concat(!Ui.hypr || Ui.canSwitch || Ui.serpSwitch !== "" ? [{ id: "windows", name: "Windows", icon: "app-window" }] : [])
     .concat(["sep", { id: "about", name: "About", icon: "info" }])

    readonly property var leaves: nav.filter(n => n !== "sep").reduce((a, n) => a.concat(n.sub ? n.sub : [n]), [])

    // ---------------- the settings ----------------
    // Each page is a list of cards; a card is a list of rows, or { custom: name }.
    // Row: { t: sw|drop|step|seg|slider|field|btn|avatar|sound, k: settings key, title, desc,
    //        icon, opts, min, max, step, unit, zero (word for 0), ph, when(), get(), set(v) }
    readonly property var schemes: [["Tonal", "scheme-tonal-spot"], ["Vibrant", "scheme-vibrant"], ["Expressive", "scheme-expressive"],
                                    ["Neutral", "scheme-neutral"], ["Fidelity", "scheme-fidelity"], ["Content", "scheme-content"],
                                    ["Mono", "scheme-monochrome"], ["Rainbow", "scheme-rainbow"], ["Fruit salad", "scheme-fruit-salad"]]
    readonly property var pages: ({
        welcome: [{ custom: "welcome" }],
        general: [[
            { t: "sw", k: "clock24", icon: "clock", title: "24-hour clock" },
            { t: "sw", k: "clockSeconds", icon: "timer", title: "Seconds" },
            { t: "seg", k: "clockDate", icon: "calendar", title: "Date", opts: [["On hover", "hover"], ["Always", "always"], ["Never", "never"]] },
            { t: "sw", k: "screenTime", icon: "hourglass", title: "Screen time" }
        ], [
            { t: "avatar", tall: 86, icon: "user", title: "Profile picture" }
        ]],
        weather: [[
            { t: "field", k: "weatherCity", icon: "map", title: "Location", ph: "Automatic" },
            { t: "seg", k: "weatherUnit", icon: "thermometer", title: "Units", opts: [["Celsius", "metric"], ["Fahrenheit", "imperial"]] },
            { t: "step", k: "weatherEvery", icon: "rotate-ccw", title: "Update every", min: 10, max: 180, step: 10, unit: " min" }
        ]],
        theme: [[
            { t: "drop", k: "font", icon: "type", title: "Font", opts: () => SetUi.fonts, w: 250, fonts: true },
            { t: "step", k: "radius", icon: "square", title: "Corner radius", min: 4, max: 28, step: 2, unit: "px" },
            { t: "slider", k: "islandOpacity", icon: "eye", title: "Opacity", min: 40, max: 100, unit: "%" },
            { t: "accent", icon: "droplet", title: "Accent" },
            { t: "seg", k: "animSpeed", icon: "zap", title: "Animations", opts: [["Slow", "slow"], ["Normal", "normal"], ["Fast", "fast"], ["Off", "off"]] },
            { t: "seg", k: "themeMode", icon: "moon", title: "Color mode", opts: [["Light", "light"], ["Dark", "dark"]], when: () => cfg.theme === "wallpaper", set: v => Ui.setTheme("wallpaper", v) },
            { t: "drop", k: "themeScheme", icon: "sparkles", title: "Palette", opts: schemes, when: () => cfg.theme === "wallpaper", set: v => Ui.setTheme("wallpaper", "", v) }
        ], [
            { t: "drop", k: "effect", icon: "cloud-snow", title: "Effects",
              opts: [["Off", "none"], ["Snow", "snow"], ["Rain", "rain"], ["Leaves", "leaves"], ["Stars", "stars"], ["Match the weather", "weather"]] }
        ], { custom: "themes" }],
        lock: [[
            { t: "step", k: "lockAfter", icon: "lock", title: "Lock after", min: 0, max: 120, step: 5, unit: " min", zero: "Never" },
            { t: "sw", k: "lockMusic", icon: "music", title: "Music" },
            { t: "btn", icon: "eye", title: "Preview", btns: [["eye", "Preview", () => root.sh("DRIFT_LOCK_TEST=1 setsid -f qs -n -p " + Quickshell.shellDir + "/lock.qml")]] }
        ]],
        island: [{ custom: "buttons" }, [
            { t: "multi", k: "chips", icon: "plus", title: "Beside the clock",
              opts: [["cloud-sun", "Weather", "weather"], ["cpu", "CPU", "cpu"], ["gauge", "GPU", "gpu"], ["memory-stick", "Memory", "mem"],
                     ["thermometer", "Temp", "temp"], ["arrow-down-up", "Network", "net"]] },
            { t: "step", k: "islandWidth", icon: "maximize-2", title: "Width", min: 220, max: 420, step: 10, unit: "px" },
            { t: "sw", k: "sides", icon: "panel-top", title: "Always show buttons" },
            { t: "sw", k: "scrollVolume", icon: "volume-2", title: "Scroll for volume" }
        ]],
        music: [[
            { t: "sw", k: "dockMusic", icon: "music", title: "Music" },
            { t: "sw", k: "trackTitle", icon: "type", title: "Track titles" },
            { t: "step", k: "titleSeconds", icon: "timer", title: "Title stays for", min: 2, max: 12, step: 1, unit: " s", when: () => cfg.trackTitle },
            { t: "step", k: "waveBars", icon: "audio-lines", title: "Wave bars", min: 3, max: 9, step: 1 },
            { t: "sw", k: "visualizer", icon: "activity", title: "Real visualizer" }
        ], [
            { t: "field", k: "musicExtra", icon: "headphones", title: "Music apps", ph: "vlc, mpv", w: 240 }
        ]],
        workspaces: [[
            { t: "sw", k: "wsPill", icon: "circle-dot", title: "Workspace dots" },
            { t: "step", k: "wsTime", icon: "timer", title: "Dots stay for", min: 600, max: 4000, step: 200, unit: " ms", when: () => cfg.wsPill },
            { t: "step", k: "wsDots", icon: "layout-grid", title: "Dots", min: 4, max: 10, step: 1, when: () => cfg.wsPill }
        ]],
        launcher: [[
            { t: "step", k: "launcherWidth", icon: "maximize-2", title: "Width", min: 480, max: 900, step: 20, unit: "px" },
            { t: "step", k: "launcherRows", icon: "layout-grid", title: "Rows", min: 4, max: 10, step: 1 },
            { t: "sw", k: "smartSort", icon: "star", title: "Most used first" }
        ], [
            { t: "drop", k: "webSearch", icon: "search", title: "Web search", opts: [["Off", "none"], ["DuckDuckGo", "duckduckgo"], ["Google", "google"], ["Brave", "brave"], ["Startpage", "startpage"]] }
        ]],
        apps: [[
            { t: "drop", icon: "globe", title: "Browser", w: 240, opts: () => SetUi.appsFor("browser"),
              get: () => SetUi.defaults["browser"] || "", set: v => SetUi.setDefault("browser", v) },
            { t: "drop", icon: "folder", title: "Files", w: 240, opts: () => SetUi.appsFor("files"),
              get: () => SetUi.defaults["files"] || "", set: v => SetUi.setDefault("files", v) },
            { t: "drop", icon: "file-text", title: "Text editor", w: 240, opts: () => SetUi.appsFor("text"),
              get: () => SetUi.defaults["text"] || "", set: v => SetUi.setDefault("text", v) },
            { t: "drop", icon: "image", title: "Images", w: 240, opts: () => SetUi.appsFor("images"),
              get: () => SetUi.defaults["images"] || "", set: v => SetUi.setDefault("images", v) },
            { t: "drop", icon: "video", title: "Video", w: 240, opts: () => SetUi.appsFor("video"),
              get: () => SetUi.defaults["video"] || "", set: v => SetUi.setDefault("video", v) },
            { t: "drop", icon: "music", title: "Music", w: 240, opts: () => SetUi.appsFor("music"),
              get: () => SetUi.defaults["music"] || "", set: v => SetUi.setDefault("music", v) },
            { t: "drop", icon: "file-text", title: "PDF", w: 240, opts: () => SetUi.appsFor("pdf"),
              get: () => SetUi.defaults["pdf"] || "", set: v => SetUi.setDefault("pdf", v) },
            { t: "field", k: "terminal", icon: "keyboard", title: "Terminal", ph: "kitty", w: 240 }
        ], { custom: "startup" }],
        widgets: [[
            { t: "multi", k: "widgets", icon: "layout-dashboard", title: "Show",
              opts: [["clock", "Clock", "clock"], ["cloud-sun", "Weather", "weather"], ["music", "Music", "music"], ["calendar", "Calendar", "calendar"]] },
            { t: "drop", k: "widgetCorner", icon: "move", title: "Corner", when: () => cfg.widgets !== "",
              opts: [["Top left", "topleft"], ["Top right", "topright"], ["Bottom left", "bottomleft"], ["Bottom right", "bottomright"]] }
        ]],
        sounds: [[
            { t: "drop", k: "soundPack", icon: "speaker", title: "Sound pack", opts: [["Off", "off"], ["Freedesktop", "freedesktop"], ["Ocean", "ocean"]] },
            { t: "slider", k: "soundVolume", icon: "volume-2", title: "Volume", min: 0, max: 100, unit: "%", when: () => cfg.soundPack !== "off" }
        ], [
            { t: "sw", k: "sfx_volume", icon: "volume-1", title: "Volume change", when: () => cfg.soundPack !== "off" },
            { t: "sw", k: "sfx_shot", icon: "camera", title: "Screenshot", when: () => cfg.soundPack !== "off" },
            { t: "sw", k: "sfx_lock", icon: "lock", title: "Lock", when: () => cfg.soundPack !== "off" },
            { t: "sw", k: "sfx_unlock", icon: "lock-open", title: "Unlock", when: () => cfg.soundPack !== "off" }
        ], [
            { t: "btn", icon: "play", title: "Try them", when: () => cfg.soundPack !== "off",
              btns: [["volume-1", "", () => Sfx.play("volume")], ["camera", "", () => Sfx.play("shot")], ["lock", "", () => Sfx.play("lock")]] }
        ]],
        osd: [[
            { t: "sw", k: "osdVolume", icon: "volume-2", title: "Volume" },
            { t: "sw", k: "osdCaps", icon: "type", title: "Caps Lock" },
            { t: "sw", k: "osdNum", icon: "calculator", title: "Num Lock" },
            { t: "step", k: "osdTime", icon: "timer", title: "Stays for", min: 800, max: 4000, step: 200, unit: " ms" }
        ]],
        ntf: [[
            { t: "sw", k: "dnd", icon: "bell-off", title: "Do not disturb" },
            { t: "sw", k: "toasts", icon: "message-circle", title: "Pop-ups" },
            { t: "sw", k: "rightClickClose", icon: "mouse", title: "Right-click closes" }
        ], [
            { t: "step", k: "toutLow", icon: "bell", title: "Low", min: 0, max: 30, step: 1, unit: " s", zero: "Until clicked" },
            { t: "step", k: "toutNormal", icon: "bell", title: "Normal", min: 0, max: 30, step: 1, unit: " s", zero: "Until clicked" },
            { t: "step", k: "toutCritical", icon: "bell-ring", title: "Urgent", min: 0, max: 60, step: 5, unit: " s", zero: "Until clicked" },
            { t: "sw", k: "overrideTimeouts", icon: "timer", title: "Override app timeouts" }
        ], [
            { t: "sw", k: "ntfSound", icon: "speaker", title: "Sound" },
            { t: "sound", icon: "music", title: "Tone", when: () => cfg.ntfSound }
        ], [
            { t: "btn", icon: "bell-ring", title: "Test notification", btns: [["bell-ring", "Send", () => root.sh("notify-send -a Driftwood 'It works' 'This is how notifications look.'")]] }
        ]],
        shot: [[
            { t: "field", k: "shotDir", icon: "folder-open", title: "Folder", ph: "~/Pictures/Screenshots", w: 250 },
            { t: "sw", k: "shotRelease", icon: "crosshair", title: "Capture on release" },
            { t: "sw", k: "shotPreview", icon: "image", title: "Preview" },
            { t: "drop", k: "ocrLang", icon: "scan-text", title: "OCR language", opts: () => SetUi.ocrLangs }
        ]],
        shelf: [[
            { t: "sw", k: "shelf", icon: "sticky-note", title: "Shelf" },
            { t: "sw", k: "hotCorner", icon: "maximize-2", title: "Hot corner", when: () => !Ui.hypr },
            { t: "seg", k: "spotLabels", icon: "type", title: "Window labels", opts: [["Always", "always"], ["Super+Tab", "tab"], ["Never", "never"]], when: () => !Ui.hypr }
        ]],
        idle: [[
            { t: "step", k: "lockAfter", icon: "lock", title: "Lock after", min: 0, max: 120, step: 5, unit: " min", zero: "Never" },
            { t: "step", k: "screenOffAfter", icon: "monitor", title: "Screen off after", min: 0, max: 120, step: 5, unit: " min", zero: "Never", when: () => Ui.hypr },
            { t: "step", k: "suspendAfter", icon: "moon", title: "Suspend after", min: 0, max: 240, step: 10, unit: " min", zero: "Never" }
        ], [
            { t: "sw", k: "caffeine", icon: "sun", title: "Stay awake" },
            { t: "sw", k: "idleRespect", icon: "video", title: "Apps can keep it awake" },
            { t: "sw", k: "idleMedia", icon: "music", title: "Awake while music plays" }
        ]],
        windows: [[
            { t: "seg", icon: "app-window", title: "Windows", desc: Ui.canSwitch ? "" : "Needs the Driftwood session", opts: [["Drift", "drift"], ["Hyprland", "hypr"]], when: () => !Ui.hypr || Ui.canSwitch,
              get: () => root.askWm || (Ui.hypr ? "hypr" : "drift"),
              set: v => root.askWm = v === (Ui.hypr ? "hypr" : "drift") ? "" : v },
            { t: "btn", icon: "rotate-ccw", title: "Switch now?", desc: "Apps close and reopen", when: () => root.askWm !== "" && Ui.canSwitch,
              btns: [["", "Cancel", () => root.askWm = ""], ["rotate-ccw", "Switch", () => { Ui.setWm(root.askWm); root.askWm = "" }]] },
            { t: "seg", icon: "panel-top", title: "Shell", opts: [["Island", "island"], ["Serpantinum", "serpantinum"]], when: () => Ui.serpSwitch !== "",
              get: () => "island", set: v => { if (v === "serpantinum") Ui.toSerpantinum() } }
        ]],
        about: [{ custom: "about" }]
    })

    // search: every row whose title or description has the words, by page
    readonly property var found: {
        const q = SetUi.query.trim().toLowerCase()
        if (!q) return []
        const out = []
        for (const l of leaves) {
            const rows = (pages[l.id] || []).filter(g => Array.isArray(g)).reduce((a, g) => a.concat(g), [])
                .filter(r => (!r.when || r.when()) && ((r.title || "") + " " + (r.desc || "") + " " + l.name).toLowerCase().includes(q))
            if (rows.length) out.push({ page: l, rows: rows })
        }
        return out
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "drift-settings"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: stage
            property bool leaving: false
            anchors.fill: parent
            opacity: 0
            Component.onCompleted: opacity = 1
            states: State { when: stage.leaving; PropertyChanges { stage.opacity: 0 } }
            Behavior on opacity { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.InOutQuad } }

            focus: true
            Keys.onEscapePressed: {
                if (SetUi.menuAt) SetUi.closeMenu()
                else if (SetUi.query) SetUi.query = ""
                else root.close()
            }
            Keys.onPressed: e => {
                if (e.key === Qt.Key_F && (e.modifiers & Qt.ControlModifier)) { search.open = true; searchInput.forceActiveFocus(); e.accepted = true }
            }

            // ---- behind it: the wallpaper, blurred, under a dark veil (as in the picker) ----
            Rectangle { anchors.fill: parent; color: Theme.ink; opacity: 0.55 }
            Image {
                anchors.fill: parent
                anchors.margins: -60
                source: root.wall ? "file://" + root.wall : ""
                sourceSize.width: 640
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                id: wallImg
            }
            MultiEffect {
                anchors.fill: wallImg
                source: wallImg
                blurEnabled: true; blur: 1; blurMax: 64
                saturation: 0.25
                opacity: wallImg.status === Image.Ready ? 0.95 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(500); easing.type: Easing.OutCubic } }
            }
            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 0
                    fillGradient: RadialGradient {
                        centerX: stage.width / 2; centerY: stage.height / 2
                        centerRadius: Math.max(stage.width, stage.height) * 0.65
                        focalX: centerX; focalY: centerY
                        GradientStop { position: 0; color: Theme.k(0.12) }
                        GradientStop { position: 1; color: Theme.k(0.7) }
                    }
                    PathRectangle { width: stage.width; height: stage.height }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 60
                spread: 0
                offset.y: 24
                color: Qt.rgba(0, 0, 0, 0.55)
                scale: card.scale
                opacity: stage.opacity
            }

            Rectangle {
                id: card
                width: Math.min(1180, parent.width - 80)
                height: Math.min(780, parent.height - 80)
                anchors.centerIn: parent
                scale: stage.leaving ? 0.97 : stage.opacity < 1 ? 0.97 + 0.03 * stage.opacity : 1
                radius: 26
                // frosted: the ink, see-through, a light top edge
                color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.34)
                border.width: 1
                border.color: Theme.c(0.14)
                Rectangle {
                    x: 30; width: parent.width - 60; height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.c(0) }
                        GradientStop { position: 0.5; color: Theme.c(0.22) }
                        GradientStop { position: 1; color: Theme.c(0) }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { SetUi.closeMenu(); stage.forceActiveFocus() } }

                // ================= sidebar =================
                Item {
                    id: side
                    width: 250
                    height: parent.height

                    // title, and the search that opens out of its button
                    Item {
                        id: search
                        property bool open: SetUi.query !== ""
                        x: 20; y: 20
                        width: side.width - 40; height: 40
                        T { x: 4; anchors.verticalCenter: parent.verticalCenter; text: "Settings"; bold: true; font.pixelSize: 17; opacity: search.open ? 0 : 1
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } } }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: search.open ? parent.width : 38; height: 38; radius: 19
                            color: Theme.c(0.055); border.width: 1; border.color: search.open ? Theme.c(0.25) : Theme.c(0.10)
                            Behavior on width { NumberAnimation { duration: Theme.dur(360); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14 }
                            TextInput {
                                id: searchInput
                                x: 36; width: parent.width - 48
                                anchors.verticalCenter: parent.verticalCenter
                                visible: search.open
                                text: SetUi.query
                                onTextChanged: SetUi.query = text
                                color: Theme.cream; selectionColor: Theme.c(0.3)
                                font.family: Theme.font; font.pixelSize: 13
                                clip: true
                                onActiveFocusChanged: if (!activeFocus && !text) search.open = false
                                Keys.onEscapePressed: { text = ""; search.open = false; stage.forceActiveFocus() }
                            }
                            MouseArea {
                                anchors.fill: parent
                                visible: !search.open
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { search.open = true; searchInput.forceActiveFocus() }
                            }
                        }
                    }

                    Flickable {
                        id: navList
                        x: 12; y: 76
                        width: side.width - 24
                        height: parent.height - y - foot.height - 20
                        contentHeight: navCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        // the highlight, gliding from tab to tab
                        Rectangle {
                            id: hl
                            readonly property Item at: SetUi.navSel && SetUi.navSel.visible && !SetUi.query ? SetUi.navSel : null
                            opacity: at ? 1 : 0
                            x: at ? at.gx : 0
                            y: at ? at.gy : 0
                            width: at ? at.width : navCol.width
                            height: 40; radius: 20
                            color: Theme.c(0.10)
                            border.width: 1; border.color: Theme.c(0.09)
                            Behavior on y { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                            Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                            Behavior on width { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                        }
                        Column {
                            id: navCol
                            width: parent.width
                            spacing: 3
                            Repeater {
                                model: root.nav
                                SNavItem {
                                    required property var modelData
                                    entry: modelData
                                    page: root.page
                                    expanded: root.expanded
                                    width: navCol.width
                                    onPicked: id => root.go(id)
                                    onToggled: id => { root.expanded = root.expanded === id ? "" : id; if (root.expanded === id) root.go(modelData.sub[0].id) }
                                }
                            }
                        }
                    }

                    // lock, suspend, log out, restart, shut down
                    SPower {
                        id: foot
                        x: 16
                        width: side.width - 32
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 18
                    }
                }

                // ================= the page =================
                Item {
                    id: body
                    x: side.width + 1
                    width: parent.width - x
                    height: parent.height
                    clip: true

                    Flickable {
                        id: scroll
                        anchors.fill: parent
                        anchors.margins: 16
                        contentHeight: pageCol.implicitHeight + 8
                        boundsBehavior: Flickable.StopAtBounds
                        onMovementStarted: SetUi.closeMenu()
                        Column {
                            id: pageCol
                            width: scroll.width
                            spacing: 10
                            opacity: 1

                            // search results, by page
                            Repeater {
                                model: root.found
                                Column {
                                    id: res
                                    required property var modelData
                                    width: pageCol.width
                                    spacing: 6
                                    Item {
                                        width: parent.width; height: 26
                                        T { x: 6; anchors.verticalCenter: parent.verticalCenter; text: res.modelData.page.name; dim: true; small: true }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.go(res.modelData.page.id) }
                                    }
                                    SGroup {
                                        Repeater {
                                            model: res.modelData.rows
                                            SRow { required property var modelData; required property int index; spec: modelData; first: index === 0 }
                                        }
                                    }
                                }
                            }
                            T { visible: SetUi.query !== "" && root.found.length === 0; x: 6; text: "Nothing matches"; dim: true }

                            // the page's name, big
                            T {
                                visible: !SetUi.query && root.page !== "welcome"
                                x: 6
                                height: 52
                                verticalAlignment: Text.AlignVCenter
                                text: (root.leaves.find(l => l.id === root.page) || { name: "" }).name
                                bold: true
                                font.pixelSize: 26
                            }

                            // the page
                            Repeater {
                                model: SetUi.query ? [] : root.pages[root.page] || []
                                Loader {
                                    id: cardL
                                    required property var modelData
                                    width: pageCol.width
                                    sourceComponent: modelData.custom ? ({ welcome: welcome, themes: themes, about: about, startup: startup, buttons: buttons })[modelData.custom] : rows
                                    Component {
                                        id: rows
                                        SGroup {
                                            width: pageCol.width
                                            Repeater {
                                                model: cardL.modelData
                                                SRow { required property var modelData; required property int index; spec: modelData; first: index === 0 }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    // fade in a new page
                    Connections {
                        target: root
                        function onPageChanged() { scroll.contentY = 0; pageFade.restart() }
                    }
                    NumberAnimation { id: pageFade; target: pageCol; property: "opacity"; from: 0; to: 1; duration: Theme.dur(260); easing.type: Easing.OutCubic }
                }

                // ================= the dropdown menu, above everything =================
                SMenu { anchors.fill: parent }
            }
        }
    }

    // ---- custom cards ----
    Component {
        id: buttons
        SIslandBtns {}
    }
    Component {
        id: startup
        SStartup {}
    }
    Component {
        id: welcome
        SWelcome { wall: root.wall; onLeave: root.close() }
    }
    Component {
        id: hero
        SGroup {
            Item {
                width: parent.width; height: 150
                Rectangle {
                    x: 28; anchors.verticalCenter: parent.verticalCenter
                    width: 86; height: 86; radius: 26
                    color: Theme.c(0.06); border.width: 1; border.color: Theme.c(0.10)
                    // the island, small
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 52; height: 18; bottomLeftRadius: 9; bottomRightRadius: 9
                        color: Theme.cream
                        Rectangle { anchors.centerIn: parent; width: 22; height: 5; radius: 2.5; color: Theme.ink }
                    }
                    Icon { anchors.centerIn: parent; anchors.verticalCenterOffset: 10; name: "sparkles"; size: 26 }
                }
                Column {
                    x: 138; anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    T { text: "Driftwood"; bold: true; font.pixelSize: 24 }
                }
            }
        }
    }
    Component {
        id: themes
        SGroup {
            Item {
                width: parent.width; height: themeHead.height + tiles.height + 14
                Item {
                    id: themeHead
                    width: parent.width; height: 52
                    Rectangle {
                        x: 14; width: 30; height: 30; radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.c(0.065)
                        Icon { anchors.centerIn: parent; name: "palette"; size: 15; opacity: 0.9 }
                    }
                    T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Color themes" }
                }
                STheme { id: tiles; x: 18; y: themeHead.height + 4; width: parent.width - 36 }
            }
        }
    }
    Component {
        id: about
        SAbout {}
    }
}
