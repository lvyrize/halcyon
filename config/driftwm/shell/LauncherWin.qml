import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// The launcher (Super+R): a compact card that grows open in the middle of the screen.
// Tabs: Apps (also sums, system actions and "> command"), Windows, Emoji, Files.
// Tab switches tabs, arrows move, Enter opens, Esc closes.
PanelWindow {
    id: lw
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "drift-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property bool shown: false
    property string query: ""
    property int tab: Ui.launcherTab
    property int sel: 0
    property bool keyNav: false              // the highlight glides only when moved by keys
    // only a mouse that really moves picks a row (not rows sliding in under a still pointer)
    property real mx: -1
    property real my: -1
    function hover(item, m, i) {
        const p = item.mapToItem(null, m.x, m.y)
        const moved = mx >= 0 && Math.abs(p.x - mx) + Math.abs(p.y - my) > 1
        mx = p.x; my = p.y
        if (moved) { keyNav = false; sel = i }
    }
    readonly property var tabs: [["Apps", "layout-grid", "Search apps, or > to run a command"],
                                 ["Windows", "app-window", "Search open windows"],
                                 ["Emoji", "sparkles", "Search emoji by name"],
                                 ["Files", "folder-open", "Search files in your home folder"]]
    readonly property int rowH: 48
    readonly property int visibleRows: Ui.cfg.launcherRows
    readonly property int emojiCols: 9
    readonly property int emojiCell: 63
    Component.onCompleted: { shown = true; intro.restart() }
    function close() { shown = false; closer.start() }
    Timer { id: closer; interval: 220; onTriggered: Ui.launcher = false }
    Connections { target: Ui; function onLauncherBye() { lw.close() } }
    // asked again for another tab while open: switch to it
    Connections { target: Ui; function onLauncherTabChanged() { lw.tab = Ui.launcherTab } }

    // rows slide in one after another when it opens or the list changes
    property real introT: 0
    NumberAnimation { id: intro; target: lw; property: "introT"; from: 0; to: 1; duration: Theme.dur(520); easing.type: Easing.OutCubic }
    function rowIn(i) { return Math.max(0, Math.min(1, introT * 1.6 - i * 0.09)) }

    // ---------- results ----------
    readonly property var entryNum: {
        const m = {}
        for (const app of Object.keys(Spots.nums)) {
            const e = DesktopEntries.byId(app) || DesktopEntries.heuristicLookup(app)
            if (e) m[e.id] = Spots.nums[app]
        }
        return m
    }
    function appItem(e) {
        return { kind: "app", key: e.id, title: e.name, sub: e.comment || e.genericName || "",
                 icon: "app-window", appIcon: Launcher.iconFor(e.icon), n: entryNum[e.id] || "" }
    }
    property var emoji: []
    property var files: []
    readonly property var items: {
        const q = query.trim()
        if (tab === 0) {
            if (q.startsWith(">")) {
                const cmd = q.slice(1).trim()
                return cmd ? [{ kind: "cmd", key: cmd, title: cmd, sub: "Run in a terminal", icon: "keyboard", appIcon: "", n: "" }] : []
            }
            if (!q) {
                // most used first, then the rest by name
                return Launcher.apps("").slice().sort((a, b) => Launcher.usage(b.id) - Launcher.usage(a.id) || a.name.localeCompare(b.name)).map(appItem)
            }
            return Launcher.search(q).map(r => {
                if (r.kind === "app") { const e = DesktopEntries.byId(r.key); return e ? appItem(e) : r }
                return Object.assign({ n: r.kind === "win" ? Spots.numOf(Spots._wins.find(w => String(w.id) === r.key)) : "" }, r)
            })
        }
        if (tab === 1) {
            const ql = q.toLowerCase()
            return Spots.recent().filter(w => !ql || (Spots.names[w.app_id] || Launcher.appName(w.app_id) + " " + w.title).toLowerCase().includes(ql)
                                                || w.title.toLowerCase().includes(ql))
                .map(w => ({ kind: "win", key: String(w.id), title: Spots.names[w.app_id] || Launcher.appName(w.app_id),
                             sub: (w.suspended ? "Asleep · " : "") + w.title, icon: "app-window", appIcon: Launcher.appIcon(w.app_id), n: Spots.numOf(w) }))
        }
        if (tab === 2) {
            const ql = q.toLowerCase()
            const out = []
            for (const e of emoji) { if (!ql || e[1].includes(ql)) { out.push({ kind: "emoji", key: e[0], title: e[1] }); if (out.length >= 270) break } }
            return out
        }
        return files
    }
    readonly property bool grid: tab === 2
    readonly property int count: items.length
    // on Windows the first row is the window you're on: start on the one before it, like Alt+Tab
    function firstSel() { return tab === 1 && !query && count > 1 ? 1 : 0 }
    onQueryChanged: { sel = firstSel(); if (tab === 3) fileTimer.restart() }
    onTabChanged: { sel = firstSel(); list.contentY = 0; intro.restart(); if (tab === 2 && !emoji.length) emojiLoad.running = true; if (tab === 3) fileTimer.restart() }
    onItemsChanged: if (sel >= count) sel = Math.max(0, count - 1)

    Process {
        id: emojiLoad
        command: ["sh", "-c", 'f="$HOME/.cache/driftwm-shell/emoji.tsv"; [ -s "$f" ] || python3 -I "$1" >/dev/null; cat "$f"', "sh", Quickshell.shellDir + "/bin/emoji-list.py"]
        stdout: StdioCollector { onStreamFinished: lw.emoji = text.split("\n").filter(l => l).map(l => l.split("\t")) }
    }
    Timer { id: fileTimer; interval: 140; onTriggered: { if (lw.query.trim().length < 2) { lw.files = []; return } fileFind.running = false; fileFind.running = true } }
    Process {
        id: fileFind
        command: ["sh", "-c", 'cd "$HOME" && fd --max-results 40 --max-depth 7 --type f --type d -- "$1" 2>/dev/null', "sh", lw.query.trim()]
        stdout: StdioCollector {
            onStreamFinished: {
                const home = Quickshell.env("HOME")
                lw.files = text.split("\n").filter(l => l).map(p => {
                    const dir = p.endsWith("/")
                    const clean = dir ? p.slice(0, -1) : p
                    const name = clean.split("/").pop()
                    return { kind: "file", key: home + "/" + clean, title: name, sub: "~/" + clean.split("/").slice(0, -1).join("/"),
                             icon: dir ? "folder-open" : "image", appIcon: Launcher.iconFor(dir ? "folder" : "text-x-generic"), n: "" }
                })
            }
        }
    }

    function open(i) {
        const r = items[i]
        if (!r) return
        if (r.kind === "emoji") Quickshell.execDetached(["wl-copy", "--", r.key])
        else if (r.kind === "file") Ui.exec("xdg-open " + Launcher.quote(r.key))
        else if (r.kind === "cmd") Ui.exec(Launcher.term(r.key, true))
        else if (r.kind === "web") Ui.exec("xdg-open " + Launcher.quote(r.key))
        else if (r.kind === "win") { const w = Spots._wins.find(x => String(x.id) === r.key); if (w) Spots.show(w) }
        else Launcher.run(r)
        if (r.kind !== "act" || ["lock", "suspend", "logout", "reboot", "poweroff", "walls", "guide"].includes(r.key)) Ui.panel = ""
        close()
    }
    function move(d) {
        if (!count) return
        keyNav = true
        sel = Math.max(0, Math.min(count - 1, sel + d))
        follow()
    }
    function rowY(i) { return grid ? Math.floor(i / emojiCols) * emojiCell : i * rowH }
    function follow() {
        const h = grid ? emojiCell : rowH, y = rowY(sel)
        if (y < list.contentY) list.contentY = y
        else if (y + h > list.contentY + list.height) list.contentY = y + h - list.height
    }

    // ---------- look ----------
    // a light veil; clicking it closes
    Rectangle {
        anchors.fill: parent
        color: Theme.k(0.28)
        opacity: lw.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: lw.close() }
    }

    Item {
        id: card
        readonly property int pad: 14
        readonly property int head: 42 + 10 + 32
        readonly property int listH: lw.grid ? Math.min(Math.ceil(lw.count / lw.emojiCols), 5) * lw.emojiCell
                                             : Math.min(lw.count, lw.visibleRows) * lw.rowH
        readonly property int full: pad * 2 + head + (lw.count ? 10 + listH : (empty.visible ? 10 + 44 : 0)) + (lw.grid && lw.count ? 30 : 0)
        width: lw.grid ? lw.emojiCols * lw.emojiCell + pad * 2 : Ui.cfg.launcherWidth
        height: lw.shown ? full : 96
        x: Math.round((lw.width - width) / 2)
        y: Math.round(lw.height * 0.2)
        opacity: lw.shown ? 1 : 0
        scale: lw.shown ? 1 : 0.97
        Behavior on height { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }

        // soft shadow, drawn with a few faint layers (the shell draws without the GPU)
        Repeater {
            model: [[18, 0.07], [10, 0.12], [4, 0.18]]
            Rectangle {
                required property var modelData
                x: -modelData[0]; y: -modelData[0] + 8
                width: card.width + modelData[0] * 2; height: card.height + modelData[0] * 2
                radius: 26 + modelData[0]
                color: Qt.rgba(0, 0, 0, modelData[1])
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: 26
            color: Theme.island
            border.width: 1
            border.color: Theme.c(0.12)
            clip: true
            MouseArea { anchors.fill: parent }   // clicks inside don't close it

            // ---- search ----
            Rectangle {
                id: field
                x: card.pad; y: card.pad
                width: parent.width - card.pad * 2; height: 42
                radius: 14
                color: Theme.c(0.06)
                border.width: 1; border.color: input.activeFocus ? Theme.c(0.22) : Theme.c(0.1)
                Icon { x: 14; name: lw.tab === 0 && lw.query.startsWith(">") ? "keyboard" : "search"; size: 16; opacity: 0.75; anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: input
                    x: 40; width: parent.width - 40 - (clear.visible ? 40 : 14)
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.cream
                    selectionColor: Theme.c(0.3)
                    font.family: Theme.font; font.pixelSize: 15
                    renderType: Text.QtRendering
                    clip: true
                    focus: true
                    onTextChanged: lw.query = text
                    Component.onCompleted: { if (Ui.launcherText) { text = Ui.launcherText; Ui.launcherText = "" } }
                    Keys.onEscapePressed: { if (text) text = ""; else lw.close() }
                    Keys.onReturnPressed: lw.open(lw.sel)
                    Keys.onEnterPressed: lw.open(lw.sel)
                    Keys.onDownPressed: lw.move(lw.grid ? lw.emojiCols : 1)
                    Keys.onUpPressed: lw.move(lw.grid ? -lw.emojiCols : -1)
                    Keys.onLeftPressed: e => { if (lw.grid) lw.move(-1); else e.accepted = false }
                    Keys.onRightPressed: e => { if (lw.grid) lw.move(1); else e.accepted = false }
                    Keys.onTabPressed: lw.tab = (lw.tab + 1) % lw.tabs.length
                    Keys.onBacktabPressed: lw.tab = (lw.tab + lw.tabs.length - 1) % lw.tabs.length
                    T { visible: !input.text; text: lw.tabs[lw.tab][2]; dim: true; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                }
                Rectangle {
                    id: clear
                    visible: input.text !== ""
                    width: 26; height: 26; radius: 9
                    anchors.right: parent.right; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: clearMa.containsMouse ? Theme.c(0.12) : "transparent"
                    Icon { anchors.centerIn: parent; name: "x"; size: 13 }
                    MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: input.text = "" }
                }
            }

            // ---- tabs: a sliding pill ----
            Rectangle {
                id: tabBar
                x: card.pad; y: field.y + field.height + 10
                width: parent.width - card.pad * 2; height: 32
                radius: 11
                color: Theme.c(0.04)
                readonly property real tw: (width - 6) / lw.tabs.length
                Rectangle {
                    x: 3 + tabBar.tw * lw.tab; y: 3
                    width: tabBar.tw; height: parent.height - 6
                    radius: 8
                    color: Theme.accent
                    Behavior on x { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                }
                Repeater {
                    model: lw.tabs
                    Item {
                        required property var modelData
                        required property int index
                        x: 3 + tabBar.tw * index; y: 3
                        width: tabBar.tw; height: parent.height - 6
                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            Icon { name: modelData[1]; size: 13; dark: lw.tab === index; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                text: modelData[0]
                                anchors.verticalCenter: parent.verticalCenter
                                color: lw.tab === index ? Theme.accentText : Theme.cream
                                opacity: lw.tab === index ? 1 : 0.7
                                font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                                renderType: Text.QtRendering
                                Behavior on color { ColorAnimation { duration: Theme.dur(250) } }
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { lw.tab = index; input.forceActiveFocus() } }
                    }
                }
            }

            // ---- the list ----
            Flickable {
                id: list
                x: card.pad; y: tabBar.y + tabBar.height + 10
                width: parent.width - card.pad * 2
                height: card.listH
                contentHeight: lw.grid ? Math.ceil(lw.count / lw.emojiCols) * lw.emojiCell : lw.count * lw.rowH
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Behavior on contentY { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }

                // the highlight, sliding to the chosen row
                Rectangle {
                    visible: lw.count > 0
                    x: lw.grid ? (lw.sel % lw.emojiCols) * lw.emojiCell + 2 : 0
                    y: lw.rowY(lw.sel) + 2
                    width: lw.grid ? lw.emojiCell - 4 : list.width
                    height: (lw.grid ? lw.emojiCell : lw.rowH) - 4
                    radius: 13
                    color: Theme.c(0.09)
                    border.width: 1; border.color: Theme.c(0.16)
                    opacity: lw.rowIn(0)
                    Behavior on y { enabled: lw.keyNav; NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
                    Behavior on x { enabled: lw.keyNav; NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
                }

                // rows
                Repeater {
                    model: lw.grid ? [] : lw.items
                    Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool on: lw.sel === index
                        y: index * lw.rowH
                        width: list.width; height: lw.rowH
                        opacity: lw.rowIn(Math.min(index, 8))
                        transform: Translate { x: -16 * (1 - lw.rowIn(Math.min(row.index, 8))) }
                        Item {
                            anchors.fill: parent
                            // the icon in a small raised box
                            Rectangle {
                                id: box
                                x: 9 + (row.on ? 3 : 0); width: 34; height: 34; radius: 10
                                anchors.verticalCenter: parent.verticalCenter
                                color: row.on ? Theme.c(0.14) : Theme.c(0.06)
                                Behavior on x { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Theme.dur(180) } }
                                Rectangle { x: 2; y: parent.height; width: parent.width - 4; height: 2; radius: 1; color: Qt.rgba(0, 0, 0, 0.18) }
                                IconImage { anchors.centerIn: parent; implicitSize: 22; visible: row.modelData.appIcon !== ""; source: row.modelData.appIcon; asynchronous: true }
                                Icon { anchors.centerIn: parent; visible: row.modelData.appIcon === ""; name: row.modelData.icon; size: 16 }
                            }
                            Column {
                                x: box.x + box.width + 12
                                width: parent.width - x - 80
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                T { width: parent.width; text: row.modelData.title; bold: row.on; font.pixelSize: row.modelData.kind === "calc" ? 16 : 13 }
                                T { width: parent.width; text: row.modelData.sub || ""; dim: true; small: true; visible: text !== "" }
                            }
                            // its Super+number, and what Enter does on the chosen row
                            Row {
                                anchors.right: parent.right; anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                T {
                                    visible: row.on
                                    anchors.verticalCenter: parent.verticalCenter
                                    dim: true; small: true
                                    text: ({ app: "Open", win: "Switch to", calc: "Copy", act: "Run", cmd: "Run", file: "Open" })[row.modelData.kind] || ""
                                }
                                Rectangle {
                                    visible: row.modelData.n !== ""
                                    width: 20; height: 20; radius: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: row.on ? Theme.accent : Theme.c(0.12)
                                    Text {
                                        anchors.centerIn: parent; text: row.modelData.n
                                        color: row.on ? Theme.accentText : Theme.cream
                                        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold; renderType: Text.QtRendering
                                    }
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: m => lw.hover(this, m, row.index)
                            onClicked: lw.open(row.index)
                        }
                    }
                }

                // emoji grid
                Repeater {
                    model: lw.grid ? lw.items : []
                    Item {
                        id: em
                        required property var modelData
                        required property int index
                        x: (index % lw.emojiCols) * lw.emojiCell
                        y: Math.floor(index / lw.emojiCols) * lw.emojiCell
                        width: lw.emojiCell; height: lw.emojiCell
                        opacity: lw.rowIn(Math.min(Math.floor(index / lw.emojiCols), 8))
                        Text {
                            anchors.centerIn: parent
                            text: em.modelData.key
                            font.pixelSize: lw.sel === em.index ? 32 : 28
                            Behavior on font.pixelSize { NumberAnimation { duration: Theme.dur(160) } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: m => lw.hover(this, m, em.index)
                            onClicked: lw.open(em.index)
                        }
                    }
                }
            }

            // emoji: the name of the one you're on
            T {
                visible: lw.grid && lw.count > 0
                x: card.pad + 4
                y: list.y + list.height + 9
                width: parent.width - card.pad * 2 - 8
                dim: true
                text: lw.grid && lw.items[lw.sel] ? lw.items[lw.sel].title + " · Enter copies" : ""
            }

            T {
                id: empty
                visible: lw.count === 0 && (lw.query.trim() !== "" || lw.tab === 3)
                x: card.pad; y: tabBar.y + tabBar.height + 22
                width: parent.width - card.pad * 2
                horizontalAlignment: Text.AlignHCenter
                dim: true
                text: lw.tab === 3 && lw.query.trim().length < 2 ? "Type at least two letters" : "Nothing matches"
            }
        }
    }
}
