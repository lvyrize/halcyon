import QtQuick

// A thin strip along a screen edge for the shelf: says where along the edge the pointer is.
MouseArea {
    property string s                 // left, right, top or bottom
    readonly property bool vert: s === "left" || s === "right"
    signal moved(real pos)
    hoverEnabled: true
    onEntered: moved(vert ? mouseY + y : mouseX + x)
    onPositionChanged: m => moved(vert ? m.y + y : m.x + x)
}
