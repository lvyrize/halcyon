import QtQuick
import Quickshell

// The shelf's Calculator: type or tap, qalc does the maths (units and conversions too:
// "10 km to mi"). Enter keeps the result and starts from it; earlier sums stay below.
Column {
    id: cc
    spacing: 10

    // the display
    Rectangle {
        width: parent.width; height: 88
        radius: 16
        color: Theme.c(0.035)
        border.width: 1; border.color: field.activeFocus ? Theme.c(0.18) : Theme.c(0.07)
        Behavior on border.color { ColorAnimation { duration: Theme.dur(200) } }
        TextInput {
            id: field
            x: 16; y: 14
            width: parent.width - 32
            text: Shelf.expr
            horizontalAlignment: TextInput.AlignRight
            color: Theme.cream
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText
            font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Medium
            renderType: Text.QtRendering
            clip: true
            onTextEdited: Shelf.calc(text)
            Keys.onReturnPressed: Shelf.commit()
            Keys.onEnterPressed: Shelf.commit()
            Keys.onEscapePressed: Shelf.open = false
            Component.onCompleted: if (Shelf.byKey) forceActiveFocus()
            T {
                anchors.right: parent.right
                visible: !field.text
                dim: true
                text: "0"
            }
        }
        T {
            x: 16; y: 50
            width: parent.width - 32
            horizontalAlignment: Text.AlignRight
            dim: Shelf.answer === ""
            font.pixelSize: 17
            font.features: { "tnum": 1 }
            text: Shelf.answer !== "" ? "= " + Shelf.answer : Shelf.expr ? "…" : " "
        }
        MouseArea { anchors.fill: parent; z: -1; onClicked: field.forceActiveFocus() }
    }

    // the keys
    Grid {
        id: keys
        columns: 4
        spacing: 6
        readonly property real kw: (cc.width - 3 * spacing) / 4
        Repeater {
            model: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "⌫", "="]
            Rectangle {
                required property string modelData
                readonly property bool op: "÷×−+()".indexOf(modelData) >= 0
                readonly property bool eq: modelData === "="
                width: keys.kw; height: 42
                radius: 12
                color: eq ? (km.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
                     : km.containsMouse ? Theme.c(0.14) : op ? Theme.c(0.08) : Theme.c(0.045)
                scale: km.pressed ? 0.95 : 1
                Behavior on color { ColorAnimation { duration: Theme.dur(140) } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(120) } }
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData
                    color: parent.eq ? Theme.accentText : Theme.cream
                    opacity: parent.op ? 0.8 : 1
                    font.family: Theme.font; font.pixelSize: 16; font.weight: parent.eq ? Font.Bold : Font.Medium
                    renderType: Text.QtRendering
                }
                MouseArea {
                    id: km
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const k = parent.modelData, e = Shelf.expr
                        if (k === "C") Shelf.calc("")
                        else if (k === "⌫") Shelf.calc(e.slice(0, -1))
                        else if (k === "=") Shelf.commit()
                        else Shelf.calc(e + ({ "÷": "/", "×": "*", "−": "-" }[k] || k))
                    }
                }
            }
        }
    }

    // earlier sums: click one to use its result, right-click to copy it
    Item {
        width: parent.width
        // only as tall as the sums there are (up to five, then it scrolls)
        height: Math.min(5, Shelf.history.length) * 32
        visible: Shelf.history.length > 0
        ListView {
            anchors.fill: parent
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: Shelf.history
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 30
                radius: 9
                color: hm.containsMouse ? Theme.c(0.08) : "transparent"
                T {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.55
                    dim: true; small: true
                    text: parent.modelData.e
                }
                T {
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.4
                    horizontalAlignment: Text.AlignRight
                    font.features: { "tnum": 1 }
                    text: parent.modelData.r
                }
                MouseArea {
                    id: hm
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => m.button === Qt.RightButton
                        ? Quickshell.execDetached(["wl-copy", parent.modelData.r])
                        : Shelf.calc(parent.modelData.r)
                }
            }
        }
    }
}
