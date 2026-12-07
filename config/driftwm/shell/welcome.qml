// The Welcome guide. Its own process, like the wallpaper picker: started by welcome.sh
// (Super+/ or the first login), quits when closed, so it costs nothing the rest of the time.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property int page: 0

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
                    [["Super", "R"], "Search for an app, an open window or a sum."],
                    [["Super", "Tab"], "Zoom out to see every window. Click one to fly back to it."],
                    [["Alt", "Tab"], "Switch to the next window, like on any other desktop."],
                    [["Super", "1-9"], "Jump to one of nine spots. Keep one app on each, like workspaces: the app is centred when you land."],
                    [["Super", "/"], "Open this guide again."]
                ] }
            ]
        },
        {
            nav: "Moving around", icon: "move",
            title: "Moving around",
            intro: "Think of the screen as a window onto a much bigger desk. Spots are nine saved places on it, one screen apart, numbered left to right.",
            groups: [
                { name: "Mouse", rows: [
                    [["Drag"], "Drag empty space to slide the view."],
                    [["Scroll"], "Scroll over empty space to zoom in and out."],
                    [["Super", "Scroll"], "Zoom from anywhere, even over a window."],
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
                { name: "Spots", rows: [
                    [["Super", "1-9"], "Go to a spot and centre the app there. Press again to switch between apps sharing it."],
                    [["Super", "Shift", "1-9"], "Put the focused window at a spot. That app opens there from now on."],
                    [["Super", "Ctrl", "1-9"], "Move a spot to where you are now."]
                ] }
            ]
        },
        {
            nav: "Keys", icon: "keyboard",
            title: "Keys",
            intro: "Super is the Windows key. Alt+Tab and Super+arrows are driftwm defaults, the rest are in ~/.config/driftwm/config.toml. Super+Alt+R reloads it after you change something.",
            groups: [
                { name: "Apps", rows: [
                    [["Super", "Q"], "Terminal (kitty)"],
                    [["Super", "R"], "Launcher: apps, open windows, sums like 12*7, and Lock, Restart or Shut down"],
                    [["Super", "C"], "Close the window. Some apps keep running in the tray."],
                    [["Super", "L"], "Lock the screen. It also locks by itself after 10 minutes (Settings)."]
                ] },
                { name: "Windows", rows: [
                    [["Alt", "Tab"], "Next window (Alt+Shift+Tab goes back)"],
                    [["Super", "Arrows"], "Jump to the nearest window in that direction"],
                    [["Super", "M"], "Fill the screen, leaving the gaps and the dock clear. Again to undo."],
                    [["Super", "Shift", "F"], "Fullscreen"]
                ] },
                { name: "View", rows: [
                    [["Super", "Tab"], "See every window (Super+W does the same)"],
                    [["Super", "0"], "Back to normal size"],
                    [["Super", "-"], "Zoom out"],
                    [["Super", "="], "Zoom in"]
                ] },
                { name: "Shell", rows: [
                    [["Super", "N"], "Notifications"],
                    [["Super", "V"], "Clipboard history. Type to search, Enter copies it again."],
                    [["Super", "B"], "System: CPU, memory, Bluetooth, and the power buttons"],
                    [["Super", "Shift", "W"], "Wallpaper picker"],
                    [["Super", "/"], "This guide"],
                    [["Super", "Alt", "R"], "Reload the config"]
                ] },
                { name: "Media and screenshots", rows: [
                    [["Super", "Space"], "Play or pause music"],
                    [["Super", "Shift", "S"], "Screenshot an area. It's copied, saved in Pictures/Screenshots, and the dock shows Edit, Folder and Delete (Print does the same)"],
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
                    ["volume-2", "Sound: output, input and the volume of each app. Scroll on it to change the volume, right-click to mute."]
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
            Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.InOutQuad } }

            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onUpPressed: root.page = Math.max(0, root.page - 1)
            Keys.onDownPressed: root.page = Math.min(root.pages.length - 1, root.page + 1)
            Keys.onTabPressed: root.page = (root.page + 1) % root.pages.length

            // dim the desktop; clicking outside the card closes the guide
            Rectangle { anchors.fill: parent; color: Theme.k(0.72) }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Rectangle {
                id: card
                width: Math.min(900, parent.width - 80)
                height: Math.min(600, parent.height - 80)
                anchors.centerIn: parent
                radius: 22
                color: Theme.ink
                border.width: 1
                border.color: Theme.c(0.10)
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
                                Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: it.modelData.icon; dark: it.on; size: 15 }
                                T {
                                    x: 38; anchors.verticalCenter: parent.verticalCenter
                                    text: it.modelData.nav
                                    color: it.on ? Theme.accentText : Theme.cream
                                    Behavior on color { ColorAnimation { duration: 260 } }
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
                            Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.InOutQuad } }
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
