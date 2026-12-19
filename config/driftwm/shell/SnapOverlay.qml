import QtQuick
import Quickshell
import Quickshell.Wayland

// The capture tool on screen. In Photo mode it shows the frozen screen, so a menu or a video
// frame that was there when you pressed Super+Shift+S is still there to pick. Video mode shows
// the live screen.
//   Photo: drag an area (taken when you let go) or click a window. The tools choose what
//          happens to it: saved, drawn on, its text or QR code copied, or a pixel's colour.
//   Video: drag an area or click a window, move on if you like, then the round button or Enter.
PanelWindow {
    id: ov
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "drift-snap"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property bool photo: Snap.mode === "photo"
    readonly property bool picker: photo && Snap.tool === "colour"
    readonly property color mark: photo ? Theme.accent : "#ff5a5f"    // red while it's about recording
    property var sel: null          // the area picked: { x, y, w, h }
    property var hov: null          // the window under the mouse
    property bool dragging: false
    property real x0: 0
    property real y0: 0
    property real mx: width / 2
    property real my: height / 2
    readonly property var hole: picker ? null : (sel || hov)
    readonly property var full: ({ x: 0, y: 0, w: width, h: height })
    readonly property real px: frozen.implicitWidth > 0 ? frozen.implicitWidth / width : 1   // image pixels per point

    readonly property var tools: [["shot", "camera", "Save and copy", "Drag over an area or click a window"],
                                  ["edit", "pencil", "Draw on it", "Pick an area to draw on"],
                                  ["text", "scan-text", "Copy its text", "Pick an area with text in it"],
                                  ["qr", "qr-code", "Read a QR code", "Pick the QR code or bar code"],
                                  ["colour", "pipette", "Pick a colour", "Click any pixel to copy its colour"]]
    readonly property var toolNow: tools.find(t => t[0] === Snap.tool) || tools[0]

    function winAt(x, y) {
        for (const r of Snap.wins) if (x >= r.x && y >= r.y && x < r.x + r.w && y < r.y + r.h) return r
        return null
    }
    // keep it on the screen
    function clip(r) {
        const x = Math.max(0, r.x), y = Math.max(0, r.y)
        return { x: x, y: y, w: Math.min(width, r.x + r.w) - x, h: Math.min(height, r.y + r.h) - y }
    }
    function finish(r) {
        const c = clip(r)
        if (c.w < 2 || c.h < 2) return
        if (photo) Snap.photo(c, px)
        else Snap.record(c)
    }
    // the round button / Enter
    function shoot() {
        if (picker) Snap.pick(mx * px, my * px)
        else finish(sel || full)
    }
    function setMode(m) { Snap.mode = m; sel = null }

    // the frozen screen (Photo), drawn at once so nothing seems to change when the tool opens
    Image {
        id: frozen
        anchors.fill: parent
        source: "file://" + Snap.freeze + "?" + Snap.stamp
        cache: true
        smooth: false
        visible: ov.photo
    }

    // a veil over everything except what you're picking
    Item {
        id: veil
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
        readonly property color c: Qt.rgba(0, 0, 0, ov.picker ? 0.18 : ov.hole ? 0.55 : 0.4)
        readonly property real hx: ov.hole ? ov.hole.x : 0
        readonly property real hy: ov.hole ? ov.hole.y : 0
        readonly property real hw: ov.hole ? ov.hole.w : 0
        readonly property real hh: ov.hole ? ov.hole.h : 0
        Rectangle { color: veil.c; x: 0; y: 0; width: parent.width; height: ov.hole ? Math.max(0, veil.hy) : parent.height }
        Rectangle { color: veil.c; visible: !!ov.hole; x: 0; y: veil.hy + veil.hh; width: parent.width; height: Math.max(0, parent.height - y) }
        Rectangle { color: veil.c; visible: !!ov.hole; x: 0; y: veil.hy; width: Math.max(0, veil.hx); height: veil.hh }
        Rectangle { color: veil.c; visible: !!ov.hole; x: veil.hx + veil.hw; y: veil.hy; width: Math.max(0, parent.width - x); height: veil.hh }

        // the outline in the accent colour (red for a recording), with corner marks on an area
        Rectangle {
            id: outline
            visible: !!ov.hole
            x: veil.hx - 2; y: veil.hy - 2; width: veil.hw + 4; height: veil.hh + 4
            color: "transparent"
            radius: ov.sel ? 3 : 12
            border.width: 2
            border.color: ov.mark
            Repeater {
                model: ov.sel ? 4 : 0
                Rectangle {
                    required property int index
                    width: 10; height: 10; radius: 3
                    color: ov.mark
                    border.width: 2; border.color: Theme.ink
                    x: (index % 2 ? outline.width : 0) - 5
                    y: (index > 1 ? outline.height : 0) - 5
                }
            }
        }
        // what it is: a size for an area, the app's name on a window
        Rectangle {
            visible: !!ov.hole && (ov.sel ? ov.sel.w > 40 : true)
            readonly property bool above: veil.hy > 44
            x: Math.max(8, Math.min(ov.width - width - 8, veil.hx))
            y: above ? veil.hy - height - 10 : veil.hy + 10
            width: what.implicitWidth + 22; height: 28; radius: 10
            color: Theme.ink
            border.width: 1; border.color: Theme.c(0.14)
            Row {
                anchors.centerIn: parent
                spacing: 8
                Rectangle { width: 6; height: 6; radius: 3; color: ov.mark; anchors.verticalCenter: parent.verticalCenter }
                T {
                    id: what
                    font.features: { "tnum": 1 }
                    text: ov.sel ? Math.round(ov.sel.w * ov.px) + " × " + Math.round(ov.sel.h * ov.px)
                         : ov.hov ? ov.hov.app : ""
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: ov.picker ? Qt.BlankCursor : Qt.CrossCursor
        onPressed: m => { ov.x0 = m.x; ov.y0 = m.y; ov.dragging = false }
        onPositionChanged: m => {
            ov.mx = m.x; ov.my = m.y
            if (ov.picker) return
            if (pressed) {
                if (!ov.dragging && (Math.abs(m.x - ov.x0) > 4 || Math.abs(m.y - ov.y0) > 4)) { ov.dragging = true; ov.hov = null }
                if (ov.dragging) ov.sel = { x: Math.min(ov.x0, m.x), y: Math.min(ov.y0, m.y), w: Math.abs(m.x - ov.x0), h: Math.abs(m.y - ov.y0) }
            } else if (!ov.sel || ov.photo) {
                const w = ov.winAt(m.x, m.y)
                if (w !== ov.hov) ov.hov = w
            }
        }
        onReleased: m => {
            if (ov.picker) { Snap.pick(m.x * ov.px, m.y * ov.px); return }
            if (ov.dragging) {
                const s = ov.sel
                ov.dragging = false
                if (!s || s.w < 4 || s.h < 4) { ov.sel = null; return }
                if (ov.photo && Ui.cfg.shotRelease) ov.finish(s)   // a photo is taken when you let go
                                                                  // (or waits for Enter: Settings → Screenshot)
            } else {
                const w = ov.winAt(m.x, m.y) || ov.full
                if (ov.photo && Ui.cfg.shotRelease) ov.finish(w)
                else { ov.sel = ov.clip(w); ov.hov = null }   // a recording waits for the button
            }
        }
    }

    // ---- the magnifier for picking a colour ----
    Item {
        id: loupe
        visible: ov.picker && !barMa.containsMouse
        readonly property int cells: 15
        readonly property int zoom: 9
        readonly property int box: cells * zoom
        readonly property bool flip: ov.mx + box + 40 > ov.width
        readonly property bool up: ov.my + box + 70 > ov.height
        x: flip ? ov.mx - box - 24 : ov.mx + 24
        y: up ? ov.my - box - 54 : ov.my + 24
        width: box; height: box + 30
        Item {
            width: loupe.box; height: loupe.box
            Shadow { radius: 14 }
        }
        Rectangle {
            width: loupe.box; height: loupe.box
            radius: 14
            color: Theme.ink
            clip: true
            Image {
                source: frozen.source
                cache: true
                smooth: false
                width: frozen.implicitWidth; height: frozen.implicitHeight
                transformOrigin: Item.TopLeft
                scale: loupe.zoom
                readonly property int cx: Math.floor(ov.mx * ov.px)
                readonly property int cy: Math.floor(ov.my * ov.px)
                x: -(cx - (loupe.cells - 1) / 2) * loupe.zoom
                y: -(cy - (loupe.cells - 1) / 2) * loupe.zoom
            }
            // the pixel it will pick
            Rectangle {
                x: (loupe.cells - 1) / 2 * loupe.zoom - 1; y: x
                width: loupe.zoom + 2; height: width
                color: "transparent"
                border.width: 2; border.color: "white"
                Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: 1; border.color: "black" }
            }
        }
        Rectangle {
            width: loupe.box; height: loupe.box
            radius: 14
            color: "transparent"
            border.width: 2; border.color: Theme.c(0.25)
        }
        Rectangle {
            y: loupe.box + 6
            anchors.horizontalCenter: parent.horizontalCenter
            width: coord.implicitWidth + 18; height: 24; radius: 8
            color: Theme.ink
            border.width: 1; border.color: Theme.c(0.14)
            T {
                id: coord
                anchors.centerIn: parent
                small: true
                font.features: { "tnum": 1 }
                text: Math.floor(ov.mx * ov.px) + ", " + Math.floor(ov.my * ov.px)
            }
        }
    }

    // ---- the title in the middle, until you start picking ----
    Item {
        id: title
        readonly property bool near: Math.abs(ov.mx - ov.width / 2) < card.width / 2 + 60
                                     && Math.abs(ov.my - ov.height / 2) < card.height / 2 + 60
        anchors.centerIn: parent
        width: card.width; height: card.height
        opacity: veil.opacity * (ov.dragging || ov.sel || ov.picker || near ? 0 : 1)
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(240); easing.type: Easing.OutCubic } }
        Rectangle {
            id: card
            width: Math.max(big.implicitWidth, sub.implicitWidth) + 56
            height: 92
            radius: 24
            color: Theme.k(0.78)
            border.width: 1; border.color: Theme.c(0.1)
            Column {
                anchors.centerIn: parent
                spacing: 6
                Text {
                    id: big
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: ov.photo ? "Select an area" : "Video mode"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    renderType: Text.QtRendering
                }
                T {
                    id: sub
                    anchors.horizontalCenter: parent.horizontalCenter
                    dim: true
                    text: ov.photo ? "or click a window  ·  Enter takes the whole screen"
                                   : "Drag an area or click a window, then press record"
                }
            }
        }
    }

    // ---- the toolbar: photo or video, the tools, and the round button ----
    Item {
        id: bar
        readonly property var r: !ov.photo && ov.sel ? ov.sel : null
        readonly property bool below: !!r && r.y + r.h + height + 40 < ov.height
        readonly property bool aboveFits: !!r && r.y - height - 40 > 0
        width: box.width; height: box.height
        x: r ? Math.max(16, Math.min(ov.width - width - 16, r.x + r.w / 2 - width / 2)) : Math.round((ov.width - width) / 2)
        y: !r ? ov.height - height - 36 : below ? r.y + r.h + 24 : aboveFits ? r.y - height - 24 : ov.height - height - 36
        Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on y { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        opacity: ov.dragging ? 0 : veil.opacity
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
        // slides up into place when it opens
        transform: Translate { id: rise; y: 24; Component.onCompleted: y = 0; Behavior on y { NumberAnimation { duration: Theme.dur(460); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } } }

        Shadow { radius: 26 }
        Rectangle {
            id: box
            width: col.implicitWidth + 24
            height: col.implicitHeight + 24
            radius: 26
            color: Theme.ink
            border.width: 1; border.color: Theme.c(0.12)
            Behavior on width { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }
            MouseArea { id: barMa; anchors.fill: parent; hoverEnabled: true }   // the toolbar isn't part of the picture

            Column {
                id: col
                anchors.centerIn: parent
                spacing: 12

                Row {
                    id: top
                    spacing: 10
                    anchors.horizontalCenter: parent.horizontalCenter

                    // Photo | Video
                    Rectangle {
                        id: seg
                        readonly property int tw: 94
                        width: tw * 2 + 6; height: 36; radius: 12
                        color: Theme.c(0.06)
                        Rectangle {
                            x: 3 + (ov.photo ? 0 : seg.tw); y: 3
                            width: seg.tw; height: 30; radius: 9
                            color: ov.photo ? Theme.accent : ov.mark
                            Behavior on x { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                            Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
                        }
                        Repeater {
                            model: [["photo", "camera", "Photo"], ["video", "video", "Video"]]
                            Item {
                                required property var modelData
                                required property int index
                                readonly property bool on: Snap.mode === modelData[0]
                                x: 3 + index * seg.tw; y: 3
                                width: seg.tw; height: 30
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Icon { name: modelData[1]; size: 15; dark: parent.parent.on && ov.photo; anchors.verticalCenter: parent.verticalCenter }
                                    Text {
                                        text: modelData[2]
                                        color: parent.parent.on ? (ov.photo ? Theme.accentText : "white") : Theme.cream
                                        opacity: parent.parent.on ? 1 : 0.7
                                        font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                                        renderType: Text.QtRendering
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ov.setMode(modelData[0]) }
                            }
                        }
                    }

                    Rectangle { width: 1; height: 22; color: Theme.c(0.12); anchors.verticalCenter: parent.verticalCenter }

                    // photo tools
                    Repeater {
                        model: ov.photo ? ov.tools : []
                        IconBtn {
                            required property var modelData
                            size: 36
                            icon: modelData[1]
                            tip: modelData[2]
                            on: Snap.tool === modelData[0]
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: { Snap.tool = modelData[0]; ov.sel = null }
                        }
                    }
                    // video: the computer's sound, and the whole screen
                    SidePill {
                        visible: !ov.photo
                        implicitHeight: 36; radius: 12
                        icon: Snap.sound ? "volume-2" : "volume-x"
                        text: Snap.sound ? "With sound" : "No sound"
                        on: Snap.sound
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: Snap.sound = !Snap.sound
                    }
                    SidePill {
                        visible: !ov.photo
                        implicitHeight: 36; radius: 12
                        icon: "monitor"
                        text: "Whole screen"
                        on: !!ov.sel && ov.sel.w >= ov.width - 1 && ov.sel.h >= ov.height - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: ov.sel = ov.full
                    }

                    Rectangle { width: 1; height: 22; color: Theme.c(0.12); anchors.verticalCenter: parent.verticalCenter }

                    // close
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: xa.containsMouse ? "#e5484d" : Theme.c(0.07)
                        Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
                        Icon { anchors.centerIn: parent; name: "x"; size: 15 }
                        MouseArea { id: xa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Snap.cancel() }
                    }
                }

                // the round button, with lines either side that fill in when you point at it
                Item {
                    width: top.implicitWidth; height: 56
                    anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: 2
                        Rectangle {
                            required property int index
                            readonly property real len: (parent.width - 56) / 2 - 18
                            x: index ? parent.width / 2 + 28 + 18 : 0
                            width: len; height: 2; radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.c(0.1)
                            Rectangle {
                                height: 2; radius: 1
                                width: shut.containsMouse ? parent.len : 0
                                x: index ? 0 : parent.len - width
                                Behavior on width { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: index ? ov.mark : "transparent" }
                                    GradientStop { position: 1; color: index ? "transparent" : ov.mark }
                                }
                            }
                        }
                    }
                    Rectangle {
                        id: ring
                        width: 56; height: 56; radius: 28
                        anchors.centerIn: parent
                        color: "transparent"
                        border.width: 2
                        border.color: shut.containsMouse ? ov.mark : Theme.c(0.3)
                        Behavior on border.color { ColorAnimation { duration: Theme.dur(220) } }
                        Rectangle {
                            anchors.centerIn: parent
                            readonly property real d: ov.photo ? 42 : 40
                            width: shut.pressed ? d - 6 : d; height: width
                            radius: ov.photo ? width / 2 : (ov.sel ? 10 : width / 2)
                            color: ov.mark
                            Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                            Behavior on radius { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
                            Icon {
                                anchors.centerIn: parent
                                visible: ov.photo
                                name: ov.toolNow[1]
                                size: 17
                                dark: true
                            }
                        }
                        MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ov.shoot() }
                    }
                }

                // what to do now, in words
                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    dim: true
                    small: true
                    text: !ov.photo ? (ov.sel ? "Enter starts  ·  Super+Shift+S stops  ·  Esc picks again"
                                              : "Drag an area or click a window  ·  Tab for photos")
                         : ov.picker ? "Click any pixel to copy its colour  ·  Esc to cancel"
                         : ov.toolNow[3] + "  ·  Tab for video"
                }
            }
        }
    }

    Item {
        focus: true
        Keys.onEscapePressed: { if (ov.sel) ov.sel = null; else if (ov.picker) Snap.tool = "shot"; else Snap.cancel() }
        Keys.onReturnPressed: ov.shoot()
        Keys.onEnterPressed: ov.shoot()
        Keys.onTabPressed: ov.setMode(ov.photo ? "video" : "photo")
        Keys.onPressed: e => {
            if (e.key === Qt.Key_P) ov.setMode("photo")
            else if (e.key === Qt.Key_V) ov.setMode("video")
            else if (e.key === Qt.Key_S && !ov.photo) Snap.sound = !Snap.sound
            else if (ov.photo && e.key >= Qt.Key_1 && e.key <= Qt.Key_5) Snap.tool = ov.tools[e.key - Qt.Key_1][0]
        }
    }
}
