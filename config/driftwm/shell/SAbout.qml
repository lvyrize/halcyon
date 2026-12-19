import QtQuick
import Quickshell
import Quickshell.Io

// Settings → About: what this is, which version, what it costs, where it lives.
Column {
    id: a
    spacing: 10
    property string version: ""
    property string ram: ""
    Process {
        running: true
        command: ["sh", "-c", 'for d in "$HOME/.local/share/driftwood" "$HOME/Documents/driftwm-dotfiles"; do [ -d "$d/.git" ] && { git -C "$d" log -1 --format="%h · %cs" 2>/dev/null; exit; }; done; echo local']
        stdout: StdioCollector { onStreamFinished: a.version = text.trim() }
    }
    Process {
        running: true
        command: ["sh", "-c", 'p=$(pgrep -fx "qs -p $1" | head -1); [ -n "$p" ] && echo $(( $(awk "/VmRSS/{print \\$2}" /proc/$p/status) / 1024 ))', "sh", Quickshell.shellDir]
        stdout: StdioCollector { onStreamFinished: a.ram = text.trim() }
    }
    SGroup {
        Item {
            width: parent.width; height: 130
            Rectangle {
                x: 28; anchors.verticalCenter: parent.verticalCenter
                width: 74; height: 74; radius: 22
                color: Theme.c(0.06); border.width: 1; border.color: Theme.c(0.10)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 44; height: 15; bottomLeftRadius: 8; bottomRightRadius: 8
                    color: Theme.cream
                }
                Icon { anchors.centerIn: parent; anchors.verticalCenterOffset: 8; name: "heart"; size: 22 }
            }
            Column {
                x: 124; anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                T { text: "Driftwood"; bold: true; font.pixelSize: 22 }
                                T { text: a.version ? "Version " + a.version : ""; dim: true; small: true }
            }
        }
    }
    // your settings as one file: save it, load one, or start over
    Cfg { id: defs; path: "" }
    property bool asking: false
    Timer { id: calm; interval: 4000; onTriggered: a.asking = false }
    function reset() {
        for (const k of Object.keys(defs.data))
            if (k !== "objectName" && typeof defs.data[k] !== "function" && Ui.cfg[k] !== defs.data[k]) Ui.cfg[k] = defs.data[k]
        Ui.setTheme(defs.data.theme, defs.data.themeMode, defs.data.themeScheme)
    }
    Process {
        id: save
        command: ["sh", "-c", 'f=$(zenity --file-selection --save --confirm-overwrite --title="Save settings" --filename="$HOME/driftwood-settings.json") && cp "$1" "$f"', "sh", Quickshell.shellDir + "/settings.json"]
    }
    Process {
        id: load
        command: ["sh", "-c", 'f=$(zenity --file-selection --title="Load settings" --file-filter="Settings | *.json") && jq -e "type == \"object\"" "$f" >/dev/null && cp "$f" "$1.new" && mv "$1.new" "$1" && jq -r ".theme + \" \" + .themeMode + \" \" + .themeScheme" "$1"', "sh", Quickshell.shellDir + "/settings.json"]
        stdout: StdioCollector { onStreamFinished: { const t = text.trim().split(" "); if (t[0]) Ui.setTheme(t[0], t[1], t[2]) } }
    }
    SGroup {
        SRow { first: true; spec: ({ t: "btn", icon: "folder-open", title: "Settings file",
                                    btns: [["download", "Save", () => save.running = true], ["folder-open", "Load", () => load.running = true]] }) }
        SRow { spec: ({ t: "btn", icon: "rotate-ccw", title: a.asking ? "Reset everything?" : "Reset",
                        btns: a.asking ? [["", "Cancel", () => a.asking = false], ["rotate-ccw", "Reset", () => { a.asking = false; a.reset() }]]
                                       : [["rotate-ccw", "Reset", () => { a.asking = true; calm.restart() }]] }) }
    }
    SGroup {
        SRow { first: true; spec: ({ t: "btn", icon: "heart", title: "GitHub",
                                    btns: [["", "Open", () => Quickshell.execDetached(["xdg-open", "https://github.com/lvyrize/driftwood"])]] }) }
        SRow { visible: a.ram !== ""; spec: ({ t: "btn", icon: "memory-stick", title: "Memory", btns: [] })
            T { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; text: a.ram + " MB"; dim: true } }
    }
}
