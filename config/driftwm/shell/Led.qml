import QtQuick
import Quickshell.Io

// One keyboard light (Caps Lock, Num Lock) from /sys/class/leds; poll() says when it flips.
FileView {
    id: l
    property bool want
    property int was: -1
    signal flipped(bool on)
    blockLoading: true
    printErrors: false
    function poll() {
        if (!want || !path) { was = -1; return }
        reload()
        const v = parseInt(text()) > 0 ? 1 : 0
        if (was !== -1 && v !== was) flipped(v === 1)
        was = v
    }
}
