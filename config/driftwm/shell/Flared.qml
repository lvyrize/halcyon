import QtQuick

// A shape joined to a screen edge (the shelf, its peek tab): a rectangle rounded only away
// from the edge, with the two flared corners where it meets the edge, like the island.
// `out` slides it in from the edge. Put it over the whole screen; it places itself.
Item {
    id: at
    property real start: 0          // along the edge
    property real len: 100
    property real depth: 40
    property real out: 1
    property real round: 20
    default property alias content: shape.data
    property string side: "left"
    readonly property bool vert: side === "left" || side === "right"
    readonly property real hide: (1 - out) * (depth + fr + 2)
    anchors.fill: parent
    visible: out > 0.001
    transform: Translate {
        x: at.side === "left" ? -at.hide : at.side === "right" ? at.hide : 0
        y: at.side === "top" ? -at.hide : at.side === "bottom" ? at.hide : 0
    }
    Fillet {
        width: fr; height: fr
        flip: at.side === "right" || at.side === "bottom"
        rotation: at.side === "top" ? 0 : 180
        x: at.vert ? (at.side === "left" ? 0 : at.width - fr) : at.start - fr
        y: at.vert ? at.start - fr : (at.side === "top" ? 0 : at.height - fr)
    }
    Fillet {
        width: fr; height: fr
        flip: at.side === "left" || at.side === "top"
        rotation: at.side === "bottom" ? 180 : 0
        x: at.vert ? (at.side === "left" ? 0 : at.width - fr) : at.start + at.len
        y: at.vert ? at.start + at.len : (at.side === "top" ? 0 : at.height - fr)
    }
    Rectangle {
        id: shape
        x: at.vert ? (at.side === "left" ? 0 : at.width - at.depth) : at.start
        y: at.vert ? at.start : (at.side === "top" ? 0 : at.height - at.depth)
        width: at.vert ? at.depth : at.len
        height: at.vert ? at.len : at.depth
        color: Theme.glass
        topLeftRadius: at.side === "right" || at.side === "bottom" ? at.round : 0
        topRightRadius: at.side === "left" || at.side === "bottom" ? at.round : 0
        bottomLeftRadius: at.side === "right" || at.side === "top" ? at.round : 0
        bottomRightRadius: at.side === "left" || at.side === "top" ? at.round : 0
    }
    property int fr: 18
}
