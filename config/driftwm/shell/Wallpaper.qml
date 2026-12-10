import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The wallpaper on Hyprland, which (unlike driftwm) doesn't draw one itself. Always a still
// picture: the Live drift needs driftwm's canvas. bin/walls-still.sh picks the file, again
// whenever the picker (Super+Shift+W) or the theme changes it.
Scope {
    id: root
    property string path: ""
    property real stamp: 0             // the same file drawn again (theme colours): load it anew

    Process {
        id: pick
        running: true
        command: [Quickshell.shellDir + "/bin/walls-still.sh"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) { root.stamp = Date.now(); root.path = p } } }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/driftwm-walls/current"
        watchChanges: true
        onFileChanged: pick.running = true
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "wallpaper-drift"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#141414"
            Image {
                anchors.fill: parent
                source: root.path ? "file://" + root.path + "?" + root.stamp : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: width
                sourceSize.height: height
                asynchronous: true
                cache: false
            }
        }
    }
}
