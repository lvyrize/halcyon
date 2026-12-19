import QtQuick

// One state of the island. Fades in after the island has started growing,
// fades out quickly when leaving.
// Put the contents in `body: Component { Column { ... } }` to build them only while the page
// is open (and throw them away after it fades out): keeps the shell's memory down.
Item {
    id: pg
    property bool shown: false
    property int pad: 12
    default property alias content: col.data
    property Component body: null
    // taller than the dock window allows: it scrolls instead of being cut off
    property int maxHeight: 590
    readonly property bool scrolls: col.implicitHeight + pad * 2 > maxHeight
    implicitHeight: Math.min(col.implicitHeight + pad * 2, maxHeight)
    height: implicitHeight
    visible: opacity > 0
    enabled: shown
    opacity: 0
    Component.onCompleted: opacity = shown ? 1 : 0
    // glides down a little as it fades in
    transform: Translate { y: Math.round((1 - pg.opacity) * -8) }
    onShownChanged: {
        anim.stop()
        pause.duration = shown ? 200 : 0
        fade.to = shown ? 1 : 0
        fade.duration = shown ? 380 : 150
        anim.start()
    }
    SequentialAnimation {
        id: anim
        PauseAnimation { id: pause }
        NumberAnimation { id: fade; target: pg; property: "opacity"; easing.type: Easing.InOutQuad }
    }
    Flickable {
        id: fl
        anchors.fill: parent
        // the island's clip is square, so keep scrolled content out of its rounded bottom corners
        anchors.bottomMargin: pg.scrolls ? 10 : 0
        contentWidth: width
        contentHeight: col.implicitHeight + pg.pad * 2
        interactive: pg.scrolls
        boundsBehavior: Flickable.StopAtBounds
        clip: pg.scrolls
        onVisibleChanged: if (!visible) contentY = 0
        Column {
            id: col
            x: pg.pad
            y: pg.pad
            width: pg.width - pg.pad * 2
            spacing: 6
            Loader {
                width: parent.width
                active: pg.body !== null && (pg.shown || pg.opacity > 0)
                sourceComponent: pg.body
            }
        }
    }
    // a soft fade at the bottom while there's more below
    Rectangle {
        visible: pg.scrolls
        anchors.bottom: parent.bottom
        width: parent.width; height: 28
        // rounded like the island's bottom (it ends 2px above it), or its square corners show
        bottomLeftRadius: 22
        bottomRightRadius: 22
        opacity: fl.contentY + fl.height < fl.contentHeight - 2 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.glass }
        }
    }
}
