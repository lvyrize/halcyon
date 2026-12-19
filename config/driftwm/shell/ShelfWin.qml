import QtQuick
import Quickshell
import Quickshell.Wayland

// The shelf on screen (see Shelf.qml), after serpantinum's quick-actions sidebar.
//
// Rest the pointer on any screen edge: a small nub peeks out where it is, and a moment later
// it grows into a slim rail joined to the edge (flared corners, like the island): pin, open,
// and one tab per tool. Click a tab, the open arrow, or drag away from the edge and the rail
// widens into the panel with that tool. Scroll on the rail to change tabs.
//
// It goes away when the pointer has been away for a moment (longer once it's open), on a
// click outside, on Esc, or with its close button; pinned, it stays until you close it.
// Super+D opens it from the left with the keyboard. The top-left corner zooms out over
// everything.
//
// The edges are separate 2px windows (ShelfEdge); this window only exists while something
// is out. Where the pointer is comes from one HoverHandler over the whole window and is
// checked against fixed zones (where the shapes end up), not the sliding shapes themselves.
Scope {
    id: root
    property var screen

    readonly property bool game: Spots.fullscreen       // never in the way of a game or a video
    readonly property bool edgesOn: Ui.cfg.shelf && !game && !(Shelf.open && Shelf.pinned)
    readonly property int islandGap: 330                // the top edge leaves the island alone

    ShelfEdge {
        id: eLeft
        screen: root.screen; s: "left"
        visible: root.edgesOn || (Ui.cfg.hotCorner && !Ui.hypr && !root.game)
        edgeOn: root.edgesOn
        cornerOn: Ui.cfg.hotCorner && !Ui.hypr && !root.game
        onMoved: (s, p) => sw.onEdge(s, p)
        onCornerHit: Spots.toggleOverview()
    }
    ShelfEdge { id: eRight; screen: root.screen; s: "right"; visible: root.edgesOn; onMoved: (s, p) => sw.onEdge(s, p) }
    ShelfEdge { id: eBottom; screen: root.screen; s: "bottom"; visible: root.edgesOn; onMoved: (s, p) => sw.onEdge(s, p) }
    ShelfEdge {
        id: eTop
        screen: root.screen; s: "top"
        visible: root.edgesOn
        skipFrom: width / 2 - root.islandGap
        skipTo: width / 2 + root.islandGap
        onMoved: (s, p) => sw.onEdge(s, p)
    }

    PanelWindow {
        id: sw
        screen: root.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "drift-shelf"
        WlrLayershell.keyboardFocus: !Shelf.open ? WlrKeyboardFocus.None
                                   : Shelf.byKey ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        // stays mapped (input mask empty while away): a surface mapping in under the pointer
        // would take it off the edge strip before its mask is set
        visible: !root.game && (Ui.cfg.shelf || Shelf.open || mode > 0)

        // ---- sizes ----
        readonly property int railD: 46                  // the rail's depth from the edge
        readonly property int peekD: 7
        readonly property int peekL: 56
        readonly property int pad: 14
        readonly property int contentW: 340              // the open tool's width
        // and its height: just what the tool needs, so no tool sits in a big empty slab
        readonly property int contentH: tool.item ? Math.min(560, Math.max(120, Math.ceil(tool.item.implicitHeight))) : 300
        readonly property int railL: 2 * 8 + 2 * 30 + 6 + 14 + rail.tabsLen
        readonly property int openL: Math.max(railL, vert ? contentH + 2 * pad + 44 : contentW + 2 * pad)
        readonly property int openD: vert ? railD + contentW + pad : railD + contentH + 44 + pad

        // ---- state ----
        property int mode: 0                             // 0 away, 1 peek, 2 rail (Shelf.open: the panel)
        property string side: "left"
        // the screen's size (this window has none while it's hidden)
        readonly property real scrW: root.screen ? root.screen.width : 1920
        readonly property real scrH: root.screen ? root.screen.height : 1080
        property real along: scrH / 2
        readonly property bool vert: side === "left" || side === "right"
        readonly property ShelfEdge edge: side === "left" ? eLeft : side === "right" ? eRight : side === "top" ? eTop : eBottom

        readonly property real tLen: Shelf.open ? openL : mode >= 2 ? railL : peekL
        readonly property real tDepth: Shelf.open ? openD : mode >= 2 ? railD : peekD
        readonly property real tStart: startFor(tLen, along)

        function startFor(len, pos) {
            const total = vert ? scrH : scrW
            let a = Math.max(26, Math.min(total - len - 26, pos - len / 2))
            if (side === "top") {
                const mid = scrW / 2
                if (pos < mid) a = Math.min(a, mid - root.islandGap - len - 18)
                else a = Math.max(a, mid + root.islandGap + 18)
            }
            return Math.round(a)
        }

        // where the shape ends up (fixed while it moves): what counts as "on it"
        Item {
            id: zone
            x: sw.vert ? (sw.side === "left" ? 0 : sw.scrW - sw.tDepth) : sw.tStart - 18
            y: sw.vert ? sw.tStart - 18 : (sw.side === "top" ? 0 : sw.scrH - sw.tDepth)
            width: sw.vert ? sw.tDepth : sw.tLen + 36
            height: sw.vert ? sw.tLen + 36 : sw.tDepth
        }
        // takes the pointer over the zone, except the outermost 2px: that stays the edge strip's,
        // so a shape appearing under a pointer resting on the edge doesn't take it away
        Item {
            id: hit
            x: zone.x + (sw.side === "left" ? 2 : 0)
            y: zone.y + (sw.side === "top" ? 2 : 0)
            width: zone.width - (sw.vert ? 2 : 0)
            height: zone.height - (sw.vert ? 0 : 2)
        }
        mask: Region {
            item: Shelf.open && !Shelf.pinned ? catcher : null
            Region { item: sw.mode > 0 || Shelf.open ? hit : null }
        }

        function close() { Shelf.open = false; Shelf.pinned = false; mode = 0 }
        function expand(t) { if (t !== undefined) Shelf.tab = t; Shelf.byKey = false; mode = 2; Shelf.open = true }
        function collapse() { Shelf.open = false }

        Connections {
            target: Shelf
            function onOutAt(side, wide) {
                if (["left", "right", "top", "bottom"].indexOf(side) < 0) return
                Shelf.open = false
                sw.side = side
                sw.along = side === "top" ? sw.scrW / 4 : (side === "bottom" ? sw.scrW : sw.scrH) / 2
                sw.mode = 2
                away.n = -15
                if (wide) Shelf.open = true
            }
            function onOpenChanged() {
                if (Shelf.open) {
                    away.n = -4                         // a little grace while it widens
                    if (sw.mode < 2) {                  // from the keyboard or the island's timer chip
                        Shelf.byKey = true
                        sw.side = "left"; sw.along = sw.scrH / 2
                        sw.mode = 2
                    }
                } else {
                    Shelf.byKey = false
                    if (!sw.inside()) sw.mode = 0
                }
            }
        }

        // ---- the edges ----
        property real edgeAt: 0                          // when the pointer was last on the edge
        property real restFrom: 0                        // since when it has rested there
        property real peekFrom: 0                        // when the nub came out
        function onEdge(s, pos) {
            if (Shelf.open) return                      // the panel stays where it is
            const now = Date.now()
            if (s !== side) {                           // another edge: start over there
                if (mode > 0) mode = 0
                side = s
                restFrom = now
            } else if (now - edgeAt > 250) restFrom = now
            edgeAt = now
            along = pos
        }

        // is the pointer on it (or on its edge, beside it), give or take a little
        HoverHandler { id: ptr }
        function inside() {
            const slack = mode >= 2 || Shelf.open ? 30 : 12
            const e = edge
            if ((e.hovered || Date.now() - edgeAt < 200) && along >= tStart - 18 - slack && along <= tStart + tLen + 18 + slack) return true
            if (!ptr.hovered) return false
            const p = ptr.point.position
            return p.x >= zone.x - slack && p.x <= zone.x + zone.width + slack
                && p.y >= zone.y - slack && p.y <= zone.y + zone.height + slack
        }
        // typing in the note or the calculator: don't pull it away mid-sentence
        readonly property var focused: keys.Window.activeFocusItem
        readonly property bool typing: Shelf.open && keys.Window.active && !!focused && focused.cursorPosition !== undefined

        // one steady tick does it all: rest on the edge -> nub -> rail; away for a moment -> gone
        Timer {
            id: away
            property int n: 0
            interval: 100
            repeat: true
            running: (root.edgesOn && (sw.mode > 0 || sw.edge.hovered)) || Shelf.open
            onTriggered: {
                const now = Date.now()
                const onEdge = sw.edge.hovered || now - sw.edgeAt < 200
                if (sw.mode === 0 && !Shelf.open) {
                    // a moment's rest first, so sweeping past an edge doesn't bring it out
                    if (onEdge && now - sw.restFrom >= 160) { sw.mode = 1; sw.peekFrom = now; n = 0 }
                    return
                }
                if (Shelf.pinned || Shelf.byKey) { n = 0; return }      // stays until you close it
                if (sw.inside() || sw.typing || drag.pressed) {
                    n = Math.min(n, 0)
                    if (sw.mode === 1 && now - sw.peekFrom >= 220) sw.mode = 2
                    return
                }
                n++
                // gone soon after you leave: 0.5 s open, 0.4 s as a rail, 0.3 s as a nub
                if (n >= (Shelf.open ? 5 : sw.mode === 2 ? 4 : 3)) { n = 0; sw.close() }
            }
        }

        // ---- open: a click anywhere else puts it away ----
        MouseArea {
            id: catcher
            anchors.fill: parent
            enabled: Shelf.open && !Shelf.pinned
            onPressed: sw.close()
            onWheel: sw.close()
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: Shelf.open
            Keys.onEscapePressed: sw.close()
        }

        // ---- the shape: nub, rail and panel are one shape that grows ----
        Flared {
            id: shape
            side: sw.side
            out: sw.mode > 0 || Shelf.open ? 1 : 0
            Behavior on out { NumberAnimation { duration: Theme.dur(340); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            start: sw.tStart
            Behavior on start { enabled: shape.out > 0.5; NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            len: sw.tLen
            Behavior on len { NumberAnimation { duration: Theme.dur(440); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            depth: sw.tDepth
            Behavior on depth { NumberAnimation { duration: Theme.dur(440); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            round: Math.min(22, depth / 2)
            fr: Math.min(16, Math.max(6, depth))

            // the nub's grip
            Rectangle {
                anchors.centerIn: parent
                width: sw.vert ? 2 : 22; height: sw.vert ? 22 : 2; radius: 1
                color: Theme.c(0.4)
                opacity: sw.mode === 1 && !Shelf.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
            }

            // ---- the rail ----
            Item {
                id: rail
                // what the tabs take along the rail: a square each, plus the names that show
                readonly property real tabsLen: Shelf.tabs.length * 36 - 6 + Math.ceil(tmA.advanceWidth) + 7
                                                + (Shelf.running && Shelf.tab !== 2 ? Math.ceil(tmT.advanceWidth) + 7 : 0)
                TextMetrics {
                    id: tmA
                    font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                    text: Shelf.tab === 2 && Shelf.running ? Shelf.clock : Shelf.tabs[Shelf.tab][1]
                }
                TextMetrics { id: tmT; font: tmA.font; text: Shelf.clock }
                x: sw.vert ? (sw.side === "left" ? 0 : parent.width - sw.railD) : 0
                y: sw.vert ? 0 : (sw.side === "top" ? 0 : parent.height - sw.railD)
                width: sw.vert ? sw.railD : parent.width
                height: sw.vert ? parent.height : sw.railD
                opacity: sw.mode >= 2 || Shelf.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(220) } }
                visible: opacity > 0.01

                // drag away from the edge to open, back towards it to close; scroll for tabs
                MouseArea {
                    id: drag
                    anchors.fill: parent
                    property real from: 0
                    function d(m) { const p = mapToItem(null, m.x, m.y); return sw.side === "left" ? p.x : sw.side === "right" ? -p.x : sw.side === "top" ? p.y : -p.y }
                    onPressed: m => from = d(m)
                    onPositionChanged: m => {
                        const dd = d(m) - from
                        if (dd > 30 && !Shelf.open) { sw.expand(); from = d(m) }
                        else if (dd < -30 && Shelf.open) { sw.collapse(); from = d(m) }
                    }
                    onWheel: w => {
                        const n = Shelf.tabs.length
                        Shelf.tab = (Shelf.tab + (w.angleDelta.y < 0 ? 1 : -1) + n) % n
                    }
                }

                Grid {
                    anchors.centerIn: parent
                    columns: sw.vert ? 1 : 99
                    spacing: 6
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter

                    IconBtn {
                        size: 30
                        icon: "pin"
                        on: Shelf.pinned
                        onClicked: Shelf.pinned = !Shelf.pinned
                    }
                    IconBtn {
                        size: 30
                        icon: "chevron-right"
                        // points away from the edge to open, back to close
                        rotation: ({ left: 0, right: 180, top: 90, bottom: -90 })[sw.side] + (Shelf.open ? 180 : 0)
                        Behavior on rotation { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }
                        onClicked: Shelf.open ? sw.collapse() : sw.expand()
                    }
                    Rectangle {
                        width: sw.vert ? 16 : 1; height: sw.vert ? 1 : 16
                        color: Theme.c(0.14)
                    }
                    Repeater {
                        id: tabs
                        model: Shelf.tabs
                        ShelfTab {
                            required property var modelData
                            required property int index
                            side: sw.side
                            icon: modelData[0]
                            active: Shelf.tab === index
                            label: index === 2 && Shelf.running ? Shelf.clock : modelData[1]
                            showLabel: active || (index === 2 && Shelf.running)
                            onClicked: Shelf.open && active ? sw.collapse() : sw.expand(index)
                        }
                    }
                }
            }

            // ---- the open tool ----
            Item {
                id: room
                x: sw.vert ? (sw.side === "left" ? sw.railD : sw.pad) : sw.pad
                y: sw.vert ? sw.pad : (sw.side === "top" ? sw.railD : sw.pad)
                width: sw.vert ? Math.max(0, parent.width - sw.railD - sw.pad) : Math.max(0, parent.width - 2 * sw.pad)
                height: sw.vert ? Math.max(0, parent.height - 2 * sw.pad) : Math.max(0, parent.height - sw.railD - sw.pad)
                clip: true
                opacity: Shelf.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Shelf.open ? 380 : 160 } }
                visible: opacity > 0.01

                Item {
                    // fixed size, centred in what's open so far: grows into view, never reflows
                    width: sw.contentW
                    height: sw.contentH + 44
                    x: Math.round((room.width - width) / 2)
                    y: Math.round((room.height - height) / 2)
                    MouseArea { anchors.fill: parent; hoverEnabled: true }   // the panel isn't "outside"

                    Item {
                        width: parent.width; height: 32
                        T {
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: 17
                            bold: true
                            text: Shelf.tabs[Shelf.tab][1] === "Calc" ? "Calculator" : Shelf.tabs[Shelf.tab][1]
                        }
                        IconBtn {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            size: 30
                            icon: "x"
                            tip: "Close (Esc)"
                            onClicked: sw.close()
                        }
                    }
                    Loader {
                        id: tool
                        y: 44
                        width: parent.width
                        height: sw.contentH
                        active: Shelf.open || room.visible
                        source: ["ShelfMap.qml", "ShelfNote.qml", "ShelfTimer.qml", "ShelfCalc.qml", "ShelfSys.qml"][Shelf.tab]
                    }
                }
            }
        }
    }
}
