import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// The shelf on screen (see Shelf.qml). Rest the pointer on any screen edge and a small tab
// peeks out where the pointer is, with the shelf's three parts on it. Point at one (or click)
// and the shelf comes out of that edge, joined to it with flared corners like the island.
// It goes away when the pointer has been well away from it for a moment, on a click outside,
// on Esc or with its close button; pinned, it stays until you close it. Super+D opens it from
// the left. The top-left corner zooms out over everything.
//
// Where the pointer is comes from one HoverHandler over the whole window and is checked
// against fixed zones (where the tab and the shelf end up), not against the sliding shapes:
// a shape sliding in under a still pointer never gets "left".
PanelWindow {
    id: sw
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "drift-shelf"
    WlrLayershell.keyboardFocus: !Shelf.open ? WlrKeyboardFocus.None
                               : byKey ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    visible: Shelf.open || (!game && (Ui.cfg.shelf || Ui.cfg.hotCorner))

    readonly property bool game: Spots.fullscreen       // never in the way of a game or a video
    readonly property int panelW: 360
    readonly property int panelH: 548
    readonly property int peekLen: 132
    readonly property int peekDepth: 38
    readonly property int fr: 18
    readonly property int islandGap: 330               // the top edge leaves the island alone
    readonly property int slack: 36                    // how far outside it the pointer may stray

    property string side: "left"                       // the edge it comes out of
    property real along: height / 2                    // where on that edge
    property bool peek: false
    property bool byKey: false                         // opened with Super+D: doesn't close on leaving
    property bool hovering: false                      // opened from the edge (not a key)
    readonly property bool vert: side === "left" || side === "right"

    // 0 = away, 1 = out
    property real slide: Shelf.open ? 1 : 0
    Behavior on slide { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    property real peekOut: peek && !Shelf.open ? 1 : 0
    Behavior on peekOut { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

    readonly property bool edgesOn: Ui.cfg.shelf && !game && !Shelf.open
    mask: Region {
        item: Shelf.open && !Shelf.pinned ? catcher : null
        Region { item: Shelf.open ? paneZone : null }
        Region { item: !Shelf.open && sw.peek ? peekZone : null }
        Region { item: sw.edgesOn ? eTopA : null }
        Region { item: sw.edgesOn ? eTopB : null }
        Region { item: sw.edgesOn ? eBottom : null }
        Region { item: sw.edgesOn ? eLeft : null }
        Region { item: sw.edgesOn ? eRight : null }
        Region { item: Ui.cfg.hotCorner && !Ui.hypr && !sw.game ? corner : null }
    }

    function close() { Shelf.open = false }
    function openTab(t) {
        Shelf.tab = t
        hovering = true; byKey = false
        Shelf.open = true
    }
    Connections {
        target: Shelf
        function onOpenChanged() {
            if (Shelf.open) {
                sw.peek = false
                away.n = -4                     // a little grace while it slides out
                if (!sw.hovering) { sw.byKey = true; sw.side = "left"; sw.along = sw.height / 2 }
            } else {
                sw.hovering = false; sw.byKey = false; Shelf.pinned = false
            }
        }
    }

    // where the tab and the shelf end up (fixed while they slide)
    function startFor(len, pos) {
        const far = (vert ? height : width) - len - fr - 8
        let a = Math.max(fr + 8, Math.min(far, pos - len / 2))
        if (side === "top") {
            const mid = width / 2
            if (pos < mid) a = Math.min(a, mid - islandGap - len - fr)
            else a = Math.max(a, mid + islandGap + fr)
        }
        return Math.round(a)
    }
    function zone(it, start, len, depth) {
        it.x = vert ? (side === "left" ? 0 : width - depth) : start - fr
        it.y = vert ? start - fr : (side === "top" ? 0 : height - depth)
        it.width = vert ? depth : len + 2 * fr
        it.height = vert ? len + 2 * fr : depth
    }
    readonly property int peekStart: startFor(peekLen, along)
    readonly property int paneStart: startFor(vert ? panelH : panelW, along)
    Item { id: peekZone; Component.onCompleted: sw.placeZones() }
    Item { id: paneZone }
    function placeZones() {
        zone(peekZone, peekStart, peekLen, peekDepth + 6)
        zone(paneZone, paneStart, vert ? panelH : panelW, vert ? panelW : panelH)
    }
    onPeekStartChanged: placeZones()
    onPaneStartChanged: placeZones()
    onSideChanged: placeZones()
    onWidthChanged: placeZones()
    onHeightChanged: placeZones()

    // is the pointer near it (inside, give or take the slack)
    function near(it, p) {
        return p.x >= it.x - slack && p.x <= it.x + it.width + slack && p.y >= it.y - slack && p.y <= it.y + it.height + slack
    }
    function onEdgeLine(p) {
        return side === "left" ? p.x <= 3 : side === "right" ? p.x >= width - 3 : side === "top" ? p.y <= 3 : p.y >= height - 3
    }

    // the pointer, anywhere over this window (it only gets it where the mask lets it in)
    // (on top of everything; a HoverHandler doesn't take the pointer from what's under it)
    Item {
        anchors.fill: parent
        z: 100
        HoverHandler { id: ptr }
    }
    // twice a second-ish: has the pointer been away? (only while the tab or the shelf is out)
    Timer {
        id: away
        property int n: 0
        interval: 110
        repeat: true
        running: sw.peek || (Shelf.open && sw.hovering && !Shelf.pinned)
        onRunningChanged: n = running ? Math.min(n, 0) : 0
        onTriggered: {
            const p = ptr.point.position
            const inside = ptr.hovered && (Shelf.open ? sw.near(paneZone, p) : (sw.near(peekZone, p) || sw.onEdgeLine(p)))
            n = inside ? Math.min(n, 0) : n + 1
            if (n >= 4) {                       // ~half a second away
                n = 0
                if (Shelf.open) sw.close(); else sw.peek = false
            }
        }
    }

    // ---- the edges ----
    function onEdge(s, pos) {
        if (Shelf.open) return
        if (peek && s !== side) peek = false
        side = s; along = pos
        if (!peek) show.restart()
    }
    Timer { id: show; interval: 140; onTriggered: { away.n = -2; sw.peek = true } }

    ShelfEdge { id: eTopA; s: "top"; onMoved: p => sw.onEdge(s, p); onExited: show.stop(); x: 6; y: 0; width: Math.max(0, sw.width / 2 - sw.islandGap - 6); height: 2 }
    ShelfEdge { id: eTopB; s: "top"; onMoved: p => sw.onEdge(s, p); onExited: show.stop(); x: sw.width / 2 + sw.islandGap; y: 0; width: Math.max(0, sw.width / 2 - sw.islandGap - 6); height: 2 }
    ShelfEdge { id: eBottom; s: "bottom"; onMoved: p => sw.onEdge(s, p); onExited: show.stop(); x: 6; y: sw.height - 2; width: sw.width - 12; height: 2 }
    ShelfEdge { id: eLeft; s: "left"; onMoved: p => sw.onEdge(s, p); onExited: show.stop(); x: 0; y: 6; width: 2; height: sw.height - 12 }
    ShelfEdge { id: eRight; s: "right"; onMoved: p => sw.onEdge(s, p); onExited: show.stop(); x: sw.width - 2; y: 6; width: 2; height: sw.height - 12 }

    // ---- the top-left corner: zoom out over everything (again: back) ----
    MouseArea {
        id: corner
        width: 3; height: 3
        hoverEnabled: true
        onContainsMouseChanged: if (containsMouse) cornerT.restart(); else cornerT.stop()
        Timer { id: cornerT; interval: 90; onTriggered: Spots.toggleOverview() }
    }

    // ---- the peek: a small tab with the three parts (click one, or rest on it) ----
    Flared {
        id: peekShape
        side: sw.side
        out: sw.peekOut
        start: sw.peekStart
        len: sw.peekLen
        depth: sw.peekDepth
        round: 14
        Behavior on start { enabled: sw.peek; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Grid {
            id: peekBtns
            anchors.centerIn: parent
            columns: sw.vert ? 1 : 3
            spacing: 4
            Repeater {
                model: [["map", "Map"], ["sticky-note", "Note"], ["timer", "Timer"]]
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool wide: index === 2 && Shelf.running && !sw.vert
                    width: sw.vert ? 30 : (wide ? 54 : 34)
                    height: sw.vert ? 34 : 30
                    radius: 9
                    color: pma.containsMouse ? Theme.c(0.16) : "transparent"
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Icon { anchors.centerIn: parent; size: 15; name: modelData[0]; visible: !parent.wide }
                    Text {
                        anchors.centerIn: parent
                        visible: parent.wide
                        text: Shelf.clock
                        color: Theme.cream
                        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        renderType: Text.QtRendering
                    }
                    MouseArea {
                        id: pma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (containsMouse && sw.peekOut > 0.9) dwell.restart(); else dwell.stop()
                        onClicked: sw.openTab(index)
                        Timer { id: dwell; interval: 300; onTriggered: if (pma.containsMouse) sw.openTab(index) }
                    }
                }
            }
        }
    }

    // ---- open: over the rest of the screen, a click outside puts it away ----
    MouseArea {
        id: catcher
        anchors.fill: parent
        enabled: Shelf.open
        onPressed: sw.close()
        onWheel: sw.close()
    }

    // ---- the shelf ----
    Flared {
        side: sw.side
        id: pane
        out: sw.slide
        start: sw.paneStart
        len: sw.vert ? sw.panelH : sw.panelW
        depth: sw.vert ? sw.panelW : sw.panelH
        round: 26

        Item {
            id: panel
            anchors.fill: parent
            MouseArea { anchors.fill: parent; hoverEnabled: true }   // the shelf itself isn't "outside"

            Item {
                focus: Shelf.open
                anchors.fill: parent
                Keys.onEscapePressed: sw.close()
            }

            Column {
                id: body
                x: 18; y: 16
                width: parent.width - 36
                spacing: 14

                // tabs, pin and close
                Row {
                    width: parent.width
                    spacing: 6
                    Rectangle {
                        id: tabs
                        readonly property var list: [["map", "Map"], ["sticky-note", "Note"], ["timer", "Timer"]]
                        readonly property real tw: (width - 6) / list.length
                        width: parent.width - 2 * (32 + 6); height: 32; radius: 11
                        color: Theme.c(0.06)
                        Rectangle {
                            x: 3 + tabs.tw * Shelf.tab; y: 3
                            width: tabs.tw; height: 26; radius: 8
                            color: Theme.accent
                            Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                        }
                        Repeater {
                            model: tabs.list
                            Item {
                                required property var modelData
                                required property int index
                                x: 3 + index * tabs.tw; y: 3
                                width: tabs.tw; height: 26
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Icon { name: modelData[0]; size: 13; dark: Shelf.tab === index; anchors.verticalCenter: parent.verticalCenter }
                                    Text {
                                        text: index === 2 && Shelf.running ? Shelf.clock : modelData[1]
                                        color: Shelf.tab === index ? Theme.accentText : Theme.cream
                                        opacity: Shelf.tab === index ? 1 : 0.7
                                        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                                        font.features: { "tnum": 1 }
                                        renderType: Text.QtRendering
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.tab = index }
                            }
                        }
                    }
                    IconBtn {
                        size: 32
                        icon: "pin"
                        on: Shelf.pinned
                        tip: Shelf.pinned ? "Unpin" : "Keep it out"
                        onClicked: Shelf.pinned = !Shelf.pinned
                    }
                    IconBtn { size: 32; icon: "x"; tip: "Close (Esc)"; onClicked: sw.close() }
                }

                // the open tab, built only while the shelf is out
                Loader {
                    width: parent.width
                    height: sw.panelH - 16 - 32 - 14 - 18
                    active: pane.visible
                    sourceComponent: [mapTab, noteTab, timerTab][Shelf.tab]
                }
            }
        }
    }

    // ================= Map: the whole canvas, small =================
    Component {
        id: mapTab
        Column {
            id: mp
            spacing: 12
            // on Hyprland: the workspace you're on (there's no canvas to fly around)
            readonly property var wins: Spots._wins.filter(w => !w.is_widget && w.onScreen !== false)
            readonly property real sw_: Quickshell.screens[0] ? Quickshell.screens[0].width : 1920
            readonly property real sh_: Quickshell.screens[0] ? Quickshell.screens[0].height : 1080
            // what you see now, in canvas units (y up, the camera is the middle)
            readonly property var view: ({ x: Spots.camX, y: Spots.camY, w: sw_ / Spots.zoom, h: sh_ / Spots.zoom })
            readonly property var b: {
                let x0 = view.x - view.w / 2, x1 = view.x + view.w / 2, y0 = view.y - view.h / 2, y1 = view.y + view.h / 2
                for (const w of wins) {
                    x0 = Math.min(x0, w.position[0] - w.size[0] / 2); x1 = Math.max(x1, w.position[0] + w.size[0] / 2)
                    y0 = Math.min(y0, w.position[1] - w.size[1] / 2); y1 = Math.max(y1, w.position[1] + w.size[1] / 2)
                }
                const px = (x1 - x0) * 0.06 + 200, py = (y1 - y0) * 0.06 + 200
                return { x0: x0 - px, x1: x1 + px, y0: y0 - py, y1: y1 + py }
            }
            readonly property real k: Math.min(box.width / (b.x1 - b.x0), box.height / (b.y1 - b.y0))
            readonly property real ox: (box.width - (b.x1 - b.x0) * k) / 2
            readonly property real oy: (box.height - (b.y1 - b.y0) * k) / 2
            function sx(x) { return ox + (x - b.x0) * k }
            function sy(y) { return oy + (b.y1 - y) * k }
            property var hot: null

            Rectangle {
                id: box
                width: parent.width; height: 270
                radius: 16
                color: Theme.c(0.035)
                border.width: 1; border.color: Theme.c(0.07)
                clip: true

                // a faint grid, so moving feels like moving
                Repeater {
                    model: 7
                    Rectangle { required property int index; x: (index + 1) * box.width / 8; width: 1; height: box.height; color: Theme.c(0.03) }
                }
                Repeater {
                    model: 4
                    Rectangle { required property int index; y: (index + 1) * box.height / 5; height: 1; width: box.width; color: Theme.c(0.03) }
                }

                // click empty canvas: fly there
                MouseArea {
                    anchors.fill: parent
                    enabled: !Ui.hypr
                    cursorShape: Qt.CrossCursor
                    onClicked: m => Quickshell.execDetached(["driftwm", "msg", "camera",
                        String(Math.round(mp.b.x0 + (m.x - mp.ox) / mp.k)), String(Math.round(mp.b.y1 - (m.y - mp.oy) / mp.k))])
                }

                Repeater {
                    model: mp.wins
                    Rectangle {
                        id: wr
                        required property var modelData
                        readonly property bool focused: modelData.id === Spots._focus
                        x: mp.sx(modelData.position[0] - modelData.size[0] / 2)
                        y: mp.sy(modelData.position[1] + modelData.size[1] / 2)
                        width: Math.max(6, modelData.size[0] * mp.k)
                        height: Math.max(5, modelData.size[1] * mp.k)
                        radius: Math.min(5, width / 4)
                        color: focused ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.28) : wma.containsMouse ? Theme.c(0.2) : Theme.c(0.11)
                        border.width: focused || wma.containsMouse ? 1.5 : 1
                        border.color: focused ? Theme.accent : Theme.c(wma.containsMouse ? 0.5 : 0.16)
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: Math.min(22, Math.floor(Math.min(parent.width, parent.height) * 0.6))
                            visible: implicitSize >= 9
                            source: Launcher.appIcon(wr.modelData.app_id)
                            asynchronous: true
                        }
                        MouseArea {
                            id: wma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: mp.hot = containsMouse ? wr.modelData : (mp.hot === wr.modelData ? null : mp.hot)
                            onClicked: Spots.show(wr.modelData)
                        }
                    }
                }

                // where you are
                Rectangle {
                    x: mp.sx(mp.view.x - mp.view.w / 2)
                    y: mp.sy(mp.view.y + mp.view.h / 2)
                    width: mp.view.w * mp.k
                    height: mp.view.h * mp.k
                    radius: 4
                    color: Theme.c(0.04)
                    border.width: 1.5
                    border.color: Theme.c(0.55)
                    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    T { x: 5; y: -height - 3; small: true; dim: true; text: "You"; visible: parent.y > 16 }
                }
            }

            // what the pointer is on, or where you are
            Item {
                width: parent.width; height: 34
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 2
                    T {
                        width: parent.width
                        bold: true
                        text: mp.hot ? Launcher.appName(mp.hot.app_id) + (Spots.numOf(mp.hot) ? "  ·  Super+" + Spots.numOf(mp.hot) : "")
                                     : mp.wins.length + (mp.wins.length === 1 ? " window" : " windows") + (Ui.hypr ? " on this workspace" : " on the canvas")
                    }
                    T {
                        width: parent.width
                        small: true; dim: true
                        font.features: { "tnum": 1 }
                        text: mp.hot ? (mp.hot.title || "") + (mp.hot.suspended ? "  ·  asleep" : "")
                                     : Ui.hypr ? "Click one to go to it"
                                     : "Here: " + Math.round(Spots.camX) + ", " + Math.round(Spots.camY) + "  ·  " + Math.round(Spots.zoom * 100) + "%  ·  click to fly"
                    }
                }
            }

            // your numbered apps, one click away
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: Object.keys(Spots.nums).map(a => ({ app: a, n: Spots.nums[a] })).sort((x, y) => x.n - y.n)
                    Rectangle {
                        id: ap
                        required property var modelData
                        readonly property bool here: Spots.current === modelData.n
                        width: 48; height: 48; radius: 14
                        color: here ? Theme.c(0.12) : apa.containsMouse ? Theme.c(0.09) : Theme.c(0.05)
                        border.width: 1; border.color: here ? Theme.c(0.25) : Theme.c(0.06)
                        Behavior on color { ColorAnimation { duration: 180 } }
                        IconImage { anchors.centerIn: parent; implicitSize: 26; source: Launcher.appIcon(ap.modelData.app); asynchronous: true }
                        Rectangle {
                            x: parent.width - 15; y: -3
                            width: 18; height: 18; radius: 9
                            color: ap.here ? Theme.accent : Theme.ink
                            border.width: 1; border.color: Theme.c(0.2)
                            Text {
                                anchors.centerIn: parent
                                text: ap.modelData.n
                                color: ap.here ? Theme.accentText : Theme.cream
                                font.family: Theme.font; font.pixelSize: 10; font.weight: Font.Bold
                                renderType: Text.QtRendering
                            }
                        }
                        MouseArea { id: apa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Spots.go(ap.modelData.n) }
                    }
                }
            }

            Row {
                spacing: 6
                SidePill { visible: !Ui.hypr; implicitHeight: 32; radius: 11; icon: "maximize-2"; text: "See everything"; onClicked: Spots.toggleOverview() }
                SidePill {
                    implicitHeight: 32; radius: 11; icon: "crosshair"; text: "Back to my window"
                    onClicked: { const w = mp.wins.find(w => w.id === Spots._focus); if (w) Spots.show(w) }
                }
            }
        }
    }

    // ================= Note: one that saves itself =================
    Component {
        id: noteTab
        Column {
            spacing: 10
            Rectangle {
                width: parent.width
                height: parent.parent.height - 44
                radius: 16
                color: Theme.c(0.035)
                border.width: 1; border.color: ed.activeFocus ? Theme.c(0.18) : Theme.c(0.07)
                Behavior on border.color { ColorAnimation { duration: 200 } }
                Flickable {
                    id: fl
                    anchors.fill: parent
                    anchors.margins: 14
                    contentHeight: ed.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    function keep(r) {
                        if (r.y < contentY) contentY = r.y
                        else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height
                    }
                    TextEdit {
                        id: ed
                        width: fl.width
                        text: Shelf.note
                        color: Theme.cream
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentText
                        font.family: Theme.font; font.pixelSize: 13
                        wrapMode: TextEdit.Wrap
                        renderType: Text.QtRendering
                        onTextChanged: Shelf.setNote(text)
                        onCursorRectangleChanged: fl.keep(cursorRectangle)
                        Component.onCompleted: if (Shelf.open) { forceActiveFocus(); cursorPosition = text.length }
                        Keys.onEscapePressed: Shelf.open = false
                        T {
                            visible: !ed.text
                            dim: true
                            text: "Jot something down. It stays here, saved."
                        }
                    }
                }
            }
            Item {
                width: parent.width; height: 30
                T {
                    anchors.verticalCenter: parent.verticalCenter
                    small: true; dim: true
                    text: Shelf.saved ? (Shelf.note ? Shelf.note.split(/\s+/).filter(x => x).length + " words · saved" : "Empty") : "Saving…"
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    SidePill {
                        implicitHeight: 30; radius: 10; icon: "clipboard"; text: "Copy"
                        onClicked: Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", Shelf.note])
                    }
                    SidePill {
                        implicitHeight: 30; radius: 10; icon: "trash-2"; text: "Clear"
                        visible: Shelf.note !== ""
                        onClicked: Shelf.setNote("")
                    }
                }
            }
        }
    }

    // ================= Timer: focus for a while =================
    Component {
        id: timerTab
        Column {
            spacing: 18
            Item { width: 1; height: 22 }
            // the ring
            Item {
                width: 210; height: 210
                anchors.horizontalCenter: parent.horizontalCenter
                Canvas {
                    id: ring
                    anchors.fill: parent
                    readonly property real p: Shelf.left / Math.max(1, Shelf.total)
                    readonly property color fg: Theme.accent
                    readonly property color bg: Theme.c(0.08)
                    onPChanged: requestPaint()
                    onFgChanged: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), c = width / 2, r = c - 8
                        g.reset()
                        g.lineWidth = 8; g.lineCap = "round"
                        g.strokeStyle = bg
                        g.beginPath(); g.arc(c, c, r, 0, Math.PI * 2); g.stroke()
                        if (p > 0) {
                            g.strokeStyle = fg
                            g.beginPath(); g.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * p); g.stroke()
                        }
                    }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Shelf.clock
                        color: Theme.cream
                        font.family: Theme.font; font.pixelSize: 46; font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        renderType: Text.QtRendering
                    }
                    T {
                        anchors.horizontalCenter: parent.horizontalCenter
                        dim: true
                        text: Shelf.running ? "Focus" : Shelf.left < Shelf.total ? "Paused" : "Ready"
                    }
                }
                // scroll on it for a minute more or less
                MouseArea {
                    anchors.fill: parent
                    onWheel: w => Shelf.add(w.angleDelta.y > 0 ? 1 : -1)
                }
            }
            // how long
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: [5, 15, 25, 50]
                    SidePill {
                        required property int modelData
                        implicitHeight: 32; radius: 11
                        text: modelData + " min"
                        on: !Shelf.running && Shelf.total === modelData * 60
                        onClicked: Shelf.setMinutes(modelData)
                    }
                }
            }
            // go / pause, and reset
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Rectangle {
                    width: 132; height: 44; radius: 15
                    color: goMa.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                    scale: goMa.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 140 } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Icon { name: Shelf.running ? "pause" : "play"; size: 15; dark: true; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: Shelf.running ? "Pause" : Shelf.left < Shelf.total ? "Go on" : "Start"
                            color: Theme.accentText
                            font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                            renderType: Text.QtRendering
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea { id: goMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.running ? Shelf.pause() : Shelf.start() }
                }
                IconBtn { size: 44; icon: "rotate-ccw"; tip: "Reset"; onClicked: Shelf.reset() }
            }
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                small: true; dim: true
                text: "Scroll on the ring for a minute more or less.\nIt keeps going when the shelf is away."
                maximumLineCount: 2
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
