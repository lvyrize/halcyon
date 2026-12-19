// Wallpaper picker. Its own process: started by Super+Shift+W, quits when closed,
// so it costs nothing while you are not using it. Uses the GPU for the 3D carousel.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root
    readonly property string home: Quickshell.env("HOME")
    property var all: []
    property var list: []
    property string filter: "all"
    property string folder: ""         // "" = every folder
    readonly property var folders: {
        const n = {}
        for (const e of all) if (e.folder) n[e.folder] = (n[e.folder] || 0) + 1
        return Object.keys(n).sort().map(k => [k, n[k]])
    }
    readonly property string wallDir: home + "/Pictures/Wallpapers"
    readonly property var everyOpts: [0, 15, 30, 60, 180]
    function everyText(m) { return m >= 60 ? m / 60 + "h" : m + "m" }
    property string query: ""
    property string style: "original"
    property bool live: false          // the picture drifts as you move around the canvas
    property real target: 0
    property real pos: 0
    property bool busy: false
    property string startName: ""
    readonly property int ci: list.length ? Math.max(0, Math.min(list.length - 1, Math.round(target))) : -1
    readonly property var cur: ci >= 0 ? list[ci] : null
    readonly property var colors: [["red", "#e04a2a"], ["orange", "#e8902a"], ["yellow", "#e3c94a"], ["green", "#4f9a4a"],
                                   ["blue", "#3a7ad8"], ["purple", "#8a6bd1"], ["pink", "#f3a6c2"], ["mono", "#bbbbbb"]]

    function cap(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : "" }
    function isFav(e) { return !!e && store.favorites.indexOf(e.name) >= 0 }
    function toggleFav() {
        if (!cur) return
        const f = store.favorites.slice(), k = f.indexOf(cur.name)
        if (k >= 0) f.splice(k, 1); else f.unshift(cur.name)
        store.favorites = f
        if (filter === "favorites") refilter(false)
    }
    function load(text) {
        try { all = JSON.parse(text) } catch (e) { return }
        refilter(false)
    }
    function refilter(reset) {
        const keep = cur ? cur.name : startName
        const q = query.toLowerCase()
        let l = all.filter(e => (!q || e.name.toLowerCase().includes(q)) && (!folder || e.folder === folder))
        if (filter === "favorites") l = l.filter(e => store.favorites.indexOf(e.name) >= 0)
        else if (filter === "history") l = store.history.map(n => l.find(e => e.name === n)).filter(e => e)
        else if (filter === "live") l = l.filter(e => e.kind === "live")
        else if (filter !== "all") l = l.filter(e => e.color === filter)
        list = l
        let t = 0
        if (!reset && keep) { const k = l.findIndex(e => e.name === keep); if (k >= 0) t = k }
        target = t
        if (startName) { pos = t; startName = "" }
    }
    function setFolder(f) { folder = f; folderMenu.open = false; refilter(true) }
    // move the wallpaper in the middle into a folder (made if it's new), then index again
    function moveTo(f) {
        folderMenu.open = false
        if (!cur || (cur.folder || "") === f) return
        const dest = wallDir + "/" + f
        startName = cur.name
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && mv -n "$2" "$1"/ && python3 -I "$3"', "sh", dest, cur.path, Quickshell.shellDir + "/bin/walls-index.py"])
        toast.show(f, true)
    }
    // the shuffle pill: every press steps through Off, 15m, 30m, 1h, 3h, for the folder shown now
    function cycleRotate() {
        const k = everyOpts.indexOf(Ui.cfg.rotateEvery)
        Ui.cfg.rotateEvery = everyOpts[(k + 1) % everyOpts.length]
        Ui.cfg.rotateFolder = folder
    }
    function setFilter(f) { filter = (filter === f && f !== "all") ? "all" : f; refilter(true) }
    function step(n) { target = Math.max(0, Math.min(list.length - 1, Math.round(target) + n)) }
    function apply() {
        if (!cur || busy) return
        busy = true
        toast.show(cur.kind !== "picture" ? "Applying…" : style === "ascii" ? "Converting to ASCII…" : style !== "original" ? "Dithering…" : live ? "Going live…" : "Applying…", false)
        applyProc.entry = cur
        applyProc.command = [root.home + "/.config/driftwm/shell/bin/walls-apply.sh", cur.path, style, live ? "live" : ""]
        applyProc.running = true
        flash.go(cur.thumb)
        carousel.pulse()
        const h = store.history.filter(n => n !== cur.name); h.unshift(cur.name)
        store.history = h.slice(0, 40)
    }
    function close() { stage.leaving = true; quitTimer.start() }

    // ---------- data ----------
    FileView {
        id: indexFile
        path: root.home + "/.cache/driftwm-walls/index.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.load(text())
    }
    FileView {
        path: Quickshell.shellDir + "/walls.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: store
            property var favorites: []
            property var history: []
        }
    }
    // pick up new wallpapers in the background
    Process { running: true; command: ["python3", "-I", Quickshell.shellDir + "/bin/walls-index.py"] }
    // start on the wallpaper that is set now (and its style)
    Process {
        running: true
        command: ["sh", "-c", 'cat "$HOME/.cache/driftwm-walls/current" 2>/dev/null || sed -n "s/^path = \\"\\(.*\\)\\"  # wallpaper$/\\1/p" "$HOME/.config/driftwm/config.toml"']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const full = lines[0] || ""
                root.live = lines[1] === "live" || lines[2] === "live"
                if (lines[1] === "live") root.style = "theme"
                if (["original", "cream", "teal", "theme", "ascii"].includes(lines[1])) root.style = lines[1]
                let n = full.split("/").pop()
                const m = full.includes("/dithered/") ? n.match(/^(.*)-(original|cream|teal|theme|ascii)(-live)?\.(png|jpg)$/) : null
                if (m) { root.style = m[2]; n = m[1] }
                const k = root.list.findIndex(e => e.name === n || e.name.replace(/\.[^.]+$/, "") === n)
                if (k >= 0) { root.target = k; root.pos = k }
            }
        }
    }
    Process {
        id: applyProc
        property var entry: null
        stdout: StdioCollector {
            onStreamFinished: {
                root.busy = false
                const t = text.trim()
                if (t.startsWith("OK")) toast.show("Wallpaper set · " + applyProc.entry.name, true)
                else toast.show(t.replace(/^ERR /, "") || "Something went wrong", true)
            }
        }
    }
    Timer { id: quitTimer; interval: 320; onTriggered: Qt.quit() }
    IpcHandler {
        target: "picker"
        function close(): void { root.close() }
        function next(): void { root.step(1) }
        function prev(): void { root.step(-1) }
        function search(q: string): void { search.text = q }
        function filter(f: string): void { root.setFilter(f) }
        function apply(): void { root.apply() }
        function folder(f: string): void { root.setFolder(f) }
        function folders(): void { folderMenu.moving = false; folderMenu.open = !folderMenu.open }
    }

    // smooth glide toward the target card
    FrameAnimation {
        running: Math.abs(root.target - root.pos) > 0.0005
        onTriggered: {
            const k = 1 - Math.pow(1 - 0.085, frameTime * 60)
            root.pos += (root.target - root.pos) * k
            if (Math.abs(root.target - root.pos) < 0.0006) root.pos = root.target
        }
    }
    Timer { id: snap; interval: 220; onTriggered: root.target = Math.round(root.target) }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "drift-walls"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: stage
            property bool leaving: false
            anchors.fill: parent
            opacity: 0
            Component.onCompleted: opacity = 1
            states: State { when: stage.leaving; PropertyChanges { stage.opacity: 0 } }
            Behavior on opacity { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.InOutQuad } }

            // ---- background: the current wallpaper, blurred, under a dark veil ----
            Rectangle { anchors.fill: parent; color: Theme.ink }
            Item {
                id: bg
                anchors.fill: parent
                anchors.margins: -40
                property string src: root.cur ? root.cur.thumb : ""
                property bool flip: false
                onSrcChanged: { flip = !flip; (flip ? bgB : bgA).source = src }
                Image { id: bgA; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; opacity: bg.flip ? 0 : 1; Behavior on opacity { NumberAnimation { duration: Theme.dur(900); easing.type: Easing.InOutQuad } } }
                Image { id: bgB; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; opacity: bg.flip ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.dur(900); easing.type: Easing.InOutQuad } } }
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64; saturation: 0.25 }
                opacity: 0.9
            }
            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeWidth: 0
                    fillGradient: RadialGradient {
                        centerX: win.width / 2; centerY: win.height / 2
                        centerRadius: Math.max(win.width, win.height) * 0.62
                        focalX: centerX; focalY: centerY
                        GradientStop { position: 0; color: Theme.k(0.18) }
                        GradientStop { position: 1; color: Theme.k(0.78) }
                    }
                    PathRectangle { width: win.width; height: win.height }
                }
            }

            // wheel anywhere scrolls the carousel
            MouseArea {
                anchors.fill: parent
                onWheel: w => {
                    const dy = w.angleDelta.y !== 0 ? w.angleDelta.y : -w.angleDelta.x
                    root.target = Math.max(0, Math.min(root.list.length - 1, root.target - dy / 120 * 0.6))
                    snap.restart()
                }
            }

            // ---- the carousel ----
            Item {
                id: carousel
                anchors.fill: parent
                property real bump: 1
                function pulse() { bumpAnim.restart() }
                SequentialAnimation {
                    id: bumpAnim
                    NumberAnimation { target: carousel; property: "bump"; to: 1.03; duration: Theme.dur(450); easing.type: Easing.InOutQuad }
                    NumberAnimation { target: carousel; property: "bump"; to: 1; duration: Theme.dur(450); easing.type: Easing.InOutQuad }
                }
                readonly property real cx: width / 2
                readonly property real cy: height * 0.47
                readonly property int cw: 560
                readonly property int ch: 315

                T {
                    visible: root.list.length === 0
                    anchors.centerIn: parent
                    text: root.all.length ? "Nothing matches" : "Loading wallpapers…"
                    dim: true
                    font.pixelSize: 14
                }

                Repeater {
                    model: 11
                    Item {
                        id: card
                        required property int index
                        readonly property int base: Math.round(root.pos) - 5
                        readonly property int i: base + (((index - base) % 11) + 11) % 11
                        readonly property var e: i >= 0 && i < root.list.length ? root.list[i] : null
                        readonly property real d: i - root.pos
                        readonly property real ad: Math.abs(d)
                        readonly property bool center: ad < 0.35
                        visible: e !== null && ad < 3.6
                        width: carousel.cw
                        height: carousel.ch
                        x: carousel.cx - width / 2 + Math.sign(d) * (Math.min(ad, 1) * 415 + Math.max(ad - 1, 0) * 258)
                        y: carousel.cy - height / 2
                        z: 100 - Math.round(ad * 10)
                        scale: (1.1 - Math.min(ad, 1) * 0.18 - Math.max(ad - 1, 0) * 0.06) * (center ? carousel.bump : 1)
                        opacity: ad > 3.4 ? 0 : Math.max(0, 1 - ad * 0.2)
                        transform: Rotation {
                            origin.x: card.width / 2; origin.y: card.height / 2
                            axis { x: 0; y: 1; z: 0 }
                            angle: Math.max(-1, Math.min(1, card.d)) * 26 + card.d * 4
                        }

                        RectangularShadow {
                            anchors.fill: face
                            radius: 18
                            blur: 34
                            offset.y: 12
                            color: Qt.rgba(0, 0, 0, 0.6)
                        }
                        ClippingRectangle {
                            id: face
                            anchors.fill: parent
                            radius: 18
                            color: Theme.c(0.06)
                            layer.enabled: card.ad > 0.02
                            layer.effect: MultiEffect { saturation: -Math.min(card.ad, 1) * 0.5 }
                            Image {
                                anchors.fill: parent
                                source: card.e ? "file://" + card.e.thumb : ""
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }
                            // sharper picture for the cards near the middle
                            Image {
                                id: hi
                                anchors.fill: parent
                                source: card.e && card.e.kind === "picture" && card.ad < 2.5 ? "file://" + card.e.path : ""
                                sourceSize: Qt.size(card.width * 1.15, card.height * 1.15)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                opacity: status === Image.Ready ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
                            }
                            Rectangle { anchors.fill: parent; color: Theme.ink; opacity: Math.min(card.ad, 3) * 0.15 }
                        }
                        // ring on the middle card
                        Rectangle {
                            anchors.fill: parent
                            radius: 18
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.cream
                            opacity: card.center ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
                        }
                        Rectangle {
                            visible: card.e && card.e.kind === "live"
                            x: 14; y: parent.height - height - 12
                            width: liveRow.implicitWidth + 16; height: 22; radius: 8
                            color: Theme.k(0.75)
                            Row { id: liveRow; anchors.centerIn: parent; spacing: 5
                                Icon { name: "play"; size: 11; anchors.verticalCenter: parent.verticalCenter }
                                T { text: "Live"; small: true; anchors.verticalCenter: parent.verticalCenter } }
                        }
                        Rectangle {
                            x: parent.width - width - 14; y: parent.height - height - 12
                            width: hintRow.implicitWidth + 18; height: 24; radius: 8
                            color: Theme.cream
                            opacity: card.center && cardMa.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
                            Row { id: hintRow; anchors.centerIn: parent; spacing: 5
                                Icon { name: "check"; dark: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Apply"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold; renderType: Text.QtRendering; anchors.verticalCenter: parent.verticalCenter } }
                        }
                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (card.center && Math.abs(root.pos - card.i) < 0.3) root.apply()
                                else root.target = card.i
                            }
                        }
                    }
                }
            }

            // ---- flash when a wallpaper is applied ----
            ClippingRectangle {
                id: flash
                property real r: 0
                property string src: ""
                function go(s) { src = "file://" + s; anim.restart() }
                x: win.width / 2 - r; y: win.height * 0.45 - r
                width: r * 2; height: r * 2; radius: r
                color: "transparent"
                opacity: 0
                z: 300
                Image {
                    x: -flash.x; y: -flash.y
                    width: win.width; height: win.height
                    source: flash.src
                    fillMode: Image.PreserveAspectCrop
                }
                ParallelAnimation {
                    id: anim
                    NumberAnimation { target: flash; property: "r"; from: 0; to: Math.hypot(win.width, win.height) * 0.6; duration: Theme.dur(700); easing.type: Easing.InOutQuad }
                    SequentialAnimation {
                        NumberAnimation { target: flash; property: "opacity"; from: 0; to: 0.9; duration: Theme.dur(600); easing.type: Easing.InOutQuad }
                        NumberAnimation { target: flash; property: "opacity"; to: 0; duration: Theme.dur(800); easing.type: Easing.InOutQuad }
                    }
                }
            }

            // ---- top tray: search, filters, colors ----
            Tray {
                id: topTray
                y: 24
                Rectangle {
                    width: 230; height: 32; radius: 12
                    color: Theme.c(0.07)
                    anchors.verticalCenter: parent.verticalCenter
                    Icon { x: 10; name: "search"; size: 13; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
                    TextInput {
                        id: search
                        x: 31; width: parent.width - 31 - cnt.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.cream
                        selectionColor: Theme.c(0.3)
                        font.family: Theme.font; font.pixelSize: 12
                        renderType: Text.QtRendering
                        clip: true
                        focus: true
                        onTextChanged: { root.query = text; root.refilter(true) }
                        Keys.onLeftPressed: root.step(-1)
                        Keys.onRightPressed: root.step(1)
                        Keys.onReturnPressed: root.apply()
                        Keys.onEnterPressed: root.apply()
                        Keys.onEscapePressed: { if (folderMenu.open) folderMenu.open = false; else if (text) text = ""; else root.close() }
                        T { visible: !search.text; text: "Search"; dim: true; anchors.verticalCenter: parent.verticalCenter }
                    }
                    T { id: cnt; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; dim: true; small: true
                        text: (root.list.length ? root.ci + 1 : 0) + " / " + root.list.length }
                }
                Rectangle {
                    id: folderBtn
                    visible: root.folders.length > 0
                    width: fRow.implicitWidth + 22; height: 32; radius: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.folder || (folderMenu.open && !folderMenu.moving) ? Theme.c(0.14) : fm.containsMouse ? Theme.c(0.09) : Theme.c(0.05)
                    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                    Row { id: fRow; anchors.centerIn: parent; spacing: 7
                        Icon { name: "folder"; size: 13; anchors.verticalCenter: parent.verticalCenter }
                        T { text: root.folder || "Folders"; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { folderMenu.moving = false; folderMenu.open = !folderMenu.open } }
                }
                Sep {}
                IconBtn { size: 30; icon: "layout-grid"; tip: "All"; on: root.filter === "all"; onClicked: root.setFilter("all") }
                IconBtn { size: 30; icon: "heart"; tip: "Favorites"; on: root.filter === "favorites"; onClicked: root.setFilter("favorites") }
                IconBtn { size: 30; icon: "rotate-ccw"; tip: "Recent"; on: root.filter === "history"; onClicked: root.setFilter("history") }
                IconBtn { size: 30; icon: "play"; tip: "Live wallpapers"; on: root.filter === "live"; onClicked: root.setFilter("live") }
                Sep {}
                Repeater {
                    model: root.colors
                    Item {
                        id: dot
                        required property var modelData
                        readonly property bool on: root.filter === modelData[0]
                        width: 20; height: 30
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            anchors.centerIn: parent
                            width: 17; height: 17; radius: 8.5
                            color: "transparent"
                            border.width: 1.5; border.color: Theme.cream
                            opacity: dot.on ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(250) } }
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 11; height: 11; radius: 5.5
                            color: dot.modelData[1]
                            scale: dm.containsMouse ? 1.25 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
                        }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setFilter(dot.modelData[0]) }
                    }
                }
            }

            // ---- bottom tray: name, style, favorite, apply ----
            Tray {
                id: botTray
                y: win.height - height - 24
                Column {
                    width: 200
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    T { width: 190; text: root.cur ? root.cur.name : "Nothing selected" }
                    T { dim: true; small: true; text: root.cur ? (root.cur.kind === "live" ? "Live" : "Picture") + " · " + root.cap(root.cur.color) : "" }
                }
                Sep {}
                Repeater {
                    model: [["original", "Original"], ["cream", "Dithered · Cream"], ["teal", "Dithered · Teal"], ["theme", "Dithered · Theme colours"], ["ascii", "ASCII"]]
                    IconBtn {
                        required property var modelData
                        size: 30; tipUp: true
                        tip: modelData[1]
                        on: root.style === modelData[0]
                        onClicked: root.style = modelData[0]
                        Image { anchors.centerIn: parent; width: 16; height: 16; source: "icons/sw-" + parent.modelData[0] + ".png"; smooth: false
                                layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: swMask } }
                    }
                }
                // Live works with every style: the picture drifts a little as you move around
                IconBtn {
                    size: 30; tipUp: true
                    tip: root.live ? "Live: on" : "Live: off"
                    on: root.live
                    onClicked: root.live = !root.live
                    Image { anchors.centerIn: parent; width: 16; height: 16; source: "icons/sw-live.png"; smooth: false
                            layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: swMask } }
                }
                Sep {}
                IconBtn { size: 30; tipUp: true; icon: "folder-input"; tip: "Move to folder"; on: folderMenu.open && folderMenu.moving
                          onClicked: { folderMenu.moving = true; folderMenu.open = !(folderMenu.open && folderMenu.moving) || !folderMenu.open } }
                Rectangle {
                    readonly property bool on: Ui.cfg.rotateEvery > 0
                    width: rotRow.implicitWidth + 20; height: 30; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: on ? Theme.c(0.14) : rotMa.containsMouse ? Theme.c(0.08) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                    Behavior on width { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
                    Row { id: rotRow; anchors.centerIn: parent; spacing: 6
                        Icon { name: "shuffle"; size: 14; anchors.verticalCenter: parent.verticalCenter }
                        T { visible: parent.parent.on; anchors.verticalCenter: parent.verticalCenter
                            text: root.everyText(Ui.cfg.rotateEvery) + (Ui.cfg.rotateFolder ? " · " + Ui.cfg.rotateFolder : "") } }
                    MouseArea { id: rotMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleRotate() }
                }
                IconBtn { size: 30; tipUp: true; icon: "heart"; tip: root.isFav(root.cur) ? "Unfavorite" : "Favorite"; on: root.isFav(root.cur); onClicked: root.toggleFav() }
                Rectangle {
                    width: applyRow.implicitWidth + 24; height: 30; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: am.containsMouse ? "#fffbe2" : Theme.cream
                    scale: am.pressed ? 0.96 : am.containsMouse ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
                    Row { id: applyRow; anchors.centerIn: parent; spacing: 6
                        Icon { name: "check"; dark: true; size: 13; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Apply"; color: Theme.ink; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold; renderType: Text.QtRendering; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.apply() }
                }
            }
            Item { id: swMask; width: 16; height: 16; layer.enabled: true; visible: false
                   Rectangle { anchors.fill: parent; radius: 5 } }

            PickFolders {
                id: folderMenu
                folders: root.folders
                current: root.folder
                x: moving ? botTray.x + botTray.width / 2 - width / 2 : topTray.x + folderBtn.x
                y: moving ? botTray.y - height - 10 : topTray.y + topTray.height + 10
                transformOrigin: moving ? Item.Bottom : Item.Top
                onPicked: n => moving ? root.moveTo(n) : root.setFolder(n)
            }

            // ---- toast ----
            Rectangle {
                id: toast
                function show(t, auto) { label.text = t; opacity = 1; if (auto) hide.restart(); else hide.stop() }
                z: 400
                anchors.horizontalCenter: parent.horizontalCenter
                y: topTray.y + topTray.height + 12
                width: label.implicitWidth + 36; height: 34; radius: 14
                color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.55)
                border.width: 1; border.color: Theme.c(0.14)
                opacity: 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(600); easing.type: Easing.InOutQuad } }
                Behavior on width { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
                T { id: label; anchors.centerIn: parent }
                Timer { id: hide; interval: 1800; onTriggered: toast.opacity = 0 }
            }
        }
    }
}
