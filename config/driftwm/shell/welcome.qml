// The Welcome guide. Its own process, like the wallpaper picker: started by welcome.sh
// (Super+/ or the first login), quits when closed, so it costs nothing the rest of the time.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property int page: 0
    // the wallpaper, for the frosted backdrop
    property string wall: ""
    Process {
        running: true
        command: ["sh", "-c", 'f=$(head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null); [ -f "$f" ] || f=$(swww query 2>/dev/null | sed -n "s/.*image: //p" | head -1); [ -f "$f" ] || f=$(hyprctl hyprpaper listactive 2>/dev/null | sed -n "s/.* = //p" | head -1); case "$f" in *.png|*.jpg|*.jpeg|*.webp|*.PNG|*.JPG) echo "$f";; esac']
        stdout: StdioCollector { onStreamFinished: root.wall = text.trim() }
    }

    // Each page: title, intro, then groups of rows. A row is [keys, text] or [icon, text]
    // (a plain string in the first slot is an icon name, a list is key caps).
    readonly property var pages: [
        {
            nav: "Start here", icon: "sparkles",
            title: "Welcome to driftwm",
            intro: "There are no workspaces here. Every window sits on one big canvas, and you move the view around it instead of sending windows to other desktops. The dock at the top holds your apps, sound, clock, settings and notifications.",
            groups: [
                { name: "First things to try", rows: [
                    [["Super", "Q"], "Open a terminal."],
                    [["Super", "R"], "Open the launcher: apps, open windows, emoji and files, each on its own tab. Type > to run a command."],
                    [["Super", "D"], "The shelf: a map of your whole canvas, a note that saves itself, a focus timer, a calculator and what your computer is up to. Rest the pointer on any screen edge and a slim rail slides out; click a tab to open it."],
                    [["Super", "Tab"], "Zoom out over everything, each window labelled with its number. Click one to go to it, or press Super+Tab again to go back."],
                    [["Alt", "Tab"], "Switch apps, most recent first. Hold Alt, tap Tab, let go."],
                    [["Super", "1-9"], "Go to an app by its number, wherever it is, and centre it. Open apps get the next free number."],
                    [["Super", "/"], "Open this guide again."]
                ] }
            ]
        },
        {
            nav: "Moving around", icon: "move",
            title: "Moving around",
            intro: "Think of the screen as a window onto a much bigger desk. Put windows wherever you like: Super+number finds them for you.",
            groups: [
                { name: "Mouse", rows: [
                    [["Drag"], "Drag empty space to slide the view."],
                    [["Scroll"], "Scroll over empty space to zoom in and out."],
                    [["Super", "Scroll"], "Go to the next or previous numbered app."],
                    [["Super", "Ctrl", "Scroll"], "Zoom from anywhere, even over a window."],
                    [["Super", "Left drag"], "Move a window."],
                    [["Super", "Right drag"], "Resize a window."],
                    [["Alt", "Middle click"], "Make a window fill the screen. Do it again to put it back."],
                    [["Click"], "Click a window that's partly off screen and the view slides over to it."]
                ] },
                { name: "Trackpad", rows: [
                    [["3 fingers"], "Swipe to slide the view."],
                    [["Pinch"], "Pinch on empty space to zoom."],
                    [["4 fingers"], "Pinch in to see every window."],
                    [["4 fingers"], "Swipe to jump to the nearest window in that direction."]
                ] },
                { name: "Apps by number", rows: [
                    [["Super", "1-9"], "Go to that app and centre it. Again: its next window, if it has more than one."],
                    [["Super", "Shift", "1-9"], "Pin the app you're in to that number for good. Then Super+number opens it when it's closed. Again to unpin."],
                    [["Super", "Tab"], "See every window with its number on it."]
                ] }
            ]
        },
        {
            nav: "Keys", icon: "keyboard",
            title: "Keys",
            intro: "Super is the Windows key. Super+arrows is built into driftwm, the rest are in ~/.config/driftwm/config.toml. Super+Alt+R reloads it after you change something.",
            groups: [
                { name: "Apps", rows: [
                    [["Super", "Q"], "Terminal (kitty)"],
                    [["Super", "R"], "Launcher: apps, windows, emoji and files (Tab switches). Sums like 12*7, > to run a command, Lock, Restart or Shut down"],
                    [["Super", "."], "Emoji: type a name, Enter copies it"],
                    [["Super", "D"], "The shelf (also: rest the pointer on any screen edge). Map, note, timer, calculator, system"],
                    [["Super", "C"], "Close the window. Some apps keep running in the tray."],
                    [["Super", "L"], "Lock the screen. It also locks by itself after 10 minutes (Settings)."]
                ] },
                { name: "Windows", rows: [
                    [["Alt", "Tab"], "Switch apps, most recent first (Alt+Shift+Tab goes back)"],
                    [["Super", "Arrows"], "Jump to the nearest window in that direction"],
                    [["Super", "M"], "Fill the screen, leaving the gaps and the dock clear. Again to undo."],
                    [["Super", "Shift", "F"], "Fullscreen"]
                ] },
                { name: "View", rows: [
                    [["Super", "Tab"], "Zoom out over everything, and back. The top-left corner of the screen does it too."],
                    [["Super", "W"], "Zoom out to see the whole canvas"],
                    [["Super", "0"], "Back to normal size"],
                    [["Super", "-"], "Zoom out"],
                    [["Super", "="], "Zoom in"]
                ] },
                { name: "Shell", rows: [
                    [["Super", "N"], "Notifications"],
                    [["Super", "V"], "Clipboard history. Type to search, Enter copies it again."],
                    [["Super", "B"], "System: CPU, GPU, memory, disk and Bluetooth"],
                    [["Super", "Shift", "W"], "Wallpaper picker"],
                    [["Super", "/"], "This guide"],
                    [["Super", "Alt", "R"], "Reload the config"]
                ] },
                { name: "Media and screenshots", rows: [
                    [["Super", "Space"], "Play or pause music"],
                    [["Super", "Shift", "S"], "Freeze the screen and capture it. Photo: drag an area or click a window. The tools save it, draw on it, copy its text, read a QR code or pick a colour (keys 1-5). Video: pick an area, then the red button or Enter."],
                    [["Super", "Shift", "S"], "While recording: stop (or Stop in the dock)"],
                    [["Super", "Print"], "Screenshot the whole screen"]
                ] }
            ]
        },
        {
            nav: "The dock", icon: "panel-top",
            title: "The dock",
            intro: "The dock sits at the top of the screen. Click something and it grows into a panel. Click again, or anywhere else, and it shrinks back.",
            groups: [
                { name: "Left", rows: [
                    ["layout-grid", "Apps running in the background. Click one to open it, right-click for its menu."],
                    ["volume-2", "Sound: pick the output and mic, set or mute each app, send an app to other speakers. Scroll on it to change the volume, right-click to mute."]
                ] },
                { name: "Middle", rows: [
                    ["calendar", "The clock. Hover to see the date, click for the calendar and weather."],
                    ["music", "When music plays, its cover and a small wave appear next to the clock. Click for the player."]
                ] },
                { name: "Right", rows: [
                    ["settings", "Settings: colors, wallpaper and dock options."],
                    ["bell", "Notifications. A dot means some are unread."]
                ] }
            ]
        },
        {
            nav: "Looks", icon: "palette",
            title: "Wallpapers and colors",
            intro: "Put your pictures in ~/Pictures/Wallpapers and the picker finds them by itself. Videos work too if mpvpaper is installed.",
            groups: [
                { name: "Wallpapers", rows: [
                    [["Super", "Shift", "W"], "Open the picker. Type to search, use the arrow keys or scroll to browse, Enter to apply, Esc to close."],
                    ["image", "Each picture can be shown as it is, dithered in cream or teal, or redrawn as ASCII art in tiny colored letters."],
                    ["settings", "Settings has a letter size option for ASCII wallpapers."]
                ] },
                { name: "Colors", rows: [
                    ["palette", "Pick one of the color presets in Settings."],
                    ["sparkles", "Or pick the sparkle button to take the colors from your wallpaper. Dark or light and the color style show up right below it."]
                ] }
            ]
        }
    ]

    function close() { stage.leaving = true; quitTimer.start() }
    Timer { id: quitTimer; interval: 320; onTriggered: Qt.quit() }
    IpcHandler {
        target: "welcome"
        function close(): void { root.close() }
        function go(n: string): void { root.page = Math.max(0, Math.min(root.pages.length - 1, parseInt(n) || 0)) }
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "drift-welcome"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: stage
            property bool leaving: false
            anchors.fill: parent
            opacity: 0
            Component.onCompleted: opacity = 1
            states: State { when: stage.leaving; PropertyChanges { stage.opacity: 0 } }
            Behavior on opacity { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.InOutQuad } }

            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onUpPressed: root.page = Math.max(0, root.page - 1)
            Keys.onDownPressed: root.page = Math.min(root.pages.length - 1, root.page + 1)
            Keys.onTabPressed: root.page = (root.page + 1) % root.pages.length

            // behind it: the wallpaper, blurred, under a dark veil (as in Settings); clicking outside closes it
            Rectangle { anchors.fill: parent; color: Theme.ink; opacity: 0.55 }
            Image {
                id: wallImg
                anchors.fill: parent; anchors.margins: -60
                source: root.wall ? "file://" + root.wall : ""
                sourceSize.width: 640
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            MultiEffect {
                anchors.fill: wallImg; source: wallImg
                blurEnabled: true; blur: 1; blurMax: 64; saturation: 0.25
                opacity: wallImg.status === Image.Ready ? 0.95 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(500); easing.type: Easing.OutCubic } }
            }
            Rectangle { anchors.fill: parent; color: Theme.k(0.35) }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Rectangle {
                id: card
                width: Math.min(900, parent.width - 80)
                height: Math.min(600, parent.height - 80)
                anchors.centerIn: parent
                radius: 26
                color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.34)
                border.width: 1
                border.color: Theme.c(0.14)
                MouseArea { anchors.fill: parent }   // clicks inside don't close it

                // ---- left: page list ----
                Item {
                    id: nav
                    width: 220
                    height: parent.height
                    Column {
                        x: 22; y: 26
                        width: nav.width - 44
                        spacing: 4
                        T { text: "driftwm"; bold: true; font.pixelSize: 18 }
                        T { text: "Welcome guide"; dim: true; small: true }
                        Item { width: 1; height: 18 }
                        Repeater {
                            model: root.pages
                            Rectangle {
                                id: it
                                required property var modelData
                                required property int index
                                readonly property bool on: root.page === index
                                width: parent.width
                                height: 34
                                radius: 17
                                color: on ? Theme.accent : im.containsMouse ? Theme.c(0.08) : Theme.c(0)
                                Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                                Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: it.modelData.icon; dark: it.on; size: 15 }
                                T {
                                    x: 38; anchors.verticalCenter: parent.verticalCenter
                                    text: it.modelData.nav
                                    color: it.on ? Theme.accentText : Theme.cream
                                    Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
                                }
                                MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.page = it.index }
                            }
                        }
                    }
                    Column {
                        x: 22
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 22
                        spacing: 3
                        T { text: "Super + /  opens this again"; dim: true; small: true }
                        T { text: "Esc closes it"; dim: true; small: true }
                    }
                }
                Rectangle { x: nav.width; y: 22; width: 1; height: parent.height - 44; color: Theme.c(0.08) }

                // ---- right: the page ----
                Item {
                    id: body
                    x: nav.width + 1
                    width: parent.width - x
                    height: parent.height
                    clip: true
                    Repeater {
                        model: root.pages
                        Flickable {
                            id: pg
                            required property var modelData
                            required property int index
                            anchors.fill: parent
                            anchors.margins: 30
                            anchors.rightMargin: 34
                            contentHeight: col.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            visible: opacity > 0
                            opacity: root.page === index ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.InOutQuad } }
                            onVisibleChanged: if (visible) contentY = 0
                            Column {
                                id: col
                                width: pg.width
                                spacing: 6
                                T { text: pg.modelData.title; bold: true; font.pixelSize: 20 }
                                Item { width: 1; height: 2 }
                                Text {
                                    width: parent.width
                                    text: pg.modelData.intro
                                    color: Theme.cream
                                    opacity: 0.7
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.2
                                    renderType: Text.QtRendering
                                }
                                Repeater {
                                    model: pg.modelData.groups
                                    Column {
                                        id: grp
                                        required property var modelData
                                        width: col.width
                                        spacing: 2
                                        Item { width: 1; height: 14 }
                                        T { text: grp.modelData.name; small: true; dim: true }
                                        Item { width: 1; height: 2 }
                                        Repeater {
                                            model: grp.modelData.rows
                                            WelcomeRow {
                                                required property var modelData
                                                // a plain string is an icon name, anything else is a list of key caps
                                                readonly property bool isIcon: typeof modelData[0] === "string"
                                                keys: isIcon ? [] : modelData[0]
                                                icon: isIcon ? modelData[0] : ""
                                                text: modelData[1]
                                            }
                                        }
                                    }
                                }
                                Item { width: 1; height: 10 }
                            }
                        }
                    }
                }
            }
        }
    }
}
