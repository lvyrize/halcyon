import QtQuick

// one or more buttons: spec.btns = [[icon, text, function], ...]
Row {
    id: b
    property var spec: ({})
    spacing: 8
    Repeater {
        model: b.spec.btns || []
        SPill {
            required property var modelData
            icon: modelData[0]; text: modelData[1]
            onClicked: modelData[2]()
        }
    }
}
