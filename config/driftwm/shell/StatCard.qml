import QtQuick

Card {
    id: sc
    property string icon
    property string label
    property string value
    property string unit: ""
    property var hist: null      // sparkline values 0..100
    property real frac: 0        // or a bar 0..1
    Row {
        spacing: 5
        Icon { name: sc.icon; size: 11; opacity: 0.5; anchors.verticalCenter: parent.verticalCenter }
        T { dim: true; small: true; text: sc.label }
    }
    Row {
        spacing: 4
        T { text: sc.value; font.pixelSize: 16 }
        T { visible: sc.unit !== ""; dim: true; small: true; text: sc.unit; anchors.baseline: parent.children[0].baseline }
    }
    Item {
        width: parent.width
        height: 22
        Row {
            visible: sc.hist !== null
            anchors.fill: parent
            spacing: 2
            Repeater {
                model: 14
                Rectangle {
                    required property int index
                    readonly property var h: sc.hist || []
                    readonly property int off: 14 - h.length
                    readonly property real val: index >= off ? h[index - off] : 0
                    width: (parent.width - 26) / 14
                    height: Math.max(2, val / 100 * parent.height)
                    anchors.bottom: parent.bottom
                    radius: 2
                    color: Theme.c(0.55)
                    Behavior on height { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
                }
            }
        }
        Slide {
            visible: sc.hist === null
            interactive: false
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            value: sc.frac
        }
    }
}
