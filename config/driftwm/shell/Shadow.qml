import QtQuick

// A soft drop shadow behind a rounded card, made of a few faint layers (the shell draws
// without the GPU, so there is no blur). Put it first inside the card's parent item.
Item {
    id: s
    property real radius: 20
    property real lift: 8              // how far below the card it falls
    property real strength: 1
    anchors.fill: parent
    z: -1
    Repeater {
        // many faint layers, so it fades smoothly instead of in bands
        model: [[18, 0.04], [15.5, 0.045], [13, 0.045], [10.5, 0.05], [8, 0.05], [6, 0.055], [4, 0.06], [2, 0.06]]
        Rectangle {
            required property var modelData
            x: -modelData[0]; y: -modelData[0] + s.lift
            width: s.width + modelData[0] * 2; height: s.height + modelData[0] * 2
            radius: s.radius + modelData[0]
            color: Qt.rgba(0, 0, 0, modelData[1] * s.strength)
        }
    }
}
