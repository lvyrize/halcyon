import QtQuick
import Quickshell
import Quickshell.Widgets

// The shelf's Note: one note that saves itself.
Column {
    id: nt
    spacing: 10
    Rectangle {
        width: parent.width
        // grows with what you write, up to a point (then it scrolls)
        height: Math.round(Math.min(400, Math.max(150, ed.implicitHeight + 28)))
        Behavior on height { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
        radius: 16
        color: Theme.c(0.035)
        border.width: 1; border.color: ed.activeFocus ? Theme.c(0.18) : Theme.c(0.07)
        Behavior on border.color { ColorAnimation { duration: Theme.dur(200) } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { ed.forceActiveFocus(); ed.cursorPosition = ed.text.length } }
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
                Component.onCompleted: { cursorPosition = text.length; if (Shelf.byKey) forceActiveFocus() }
                Keys.onEscapePressed: Shelf.open = false
                T {
                    visible: !ed.text
                    dim: true
                    text: "Write something…"
                }
            }
        }
    }
    Item {
        width: parent.width; height: 30
        visible: Shelf.note !== ""
        T {
            anchors.verticalCenter: parent.verticalCenter
            small: true; dim: true
            text: Shelf.saved ? Shelf.note.split(/\s+/).filter(x => x).length + " words" : "Saving…"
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
                onClicked: Shelf.setNote("")
            }
        }
    }
}
