import QtQuick
import qs.core
import "../scene/art.js" as Art

Row {
    id: root
    property string value: ""
    property real cell: 10
    property color tone: Look.accent
    spacing: cell
    Repeater {
        model: root.value.length
        Grid {
            required property int index
            readonly property string ch: root.value[index] ?? "0"
            readonly property bool colon: ch === ":"
            columns: colon ? 1 : 3
            spacing: Math.max(1, root.cell * 0.14)
            Repeater {
                model: parent.colon ? 5 : 15
                Rectangle {
                    required property int index
                    readonly property bool on: parent.colon ? index % 2 === 1 : (Art.digits[parent.ch] ?? "")[index] === "1"
                    width: root.cell
                    height: root.cell
                    radius: root.cell * 0.16
                    color: root.tone
                    opacity: on ? 1 : 0.07
                    scale: on ? 1 : 0.7
                    Behavior on opacity { NumberAnimation { duration: Look.ms(380) } }
                    Behavior on scale { NumberAnimation { duration: Look.ms(380); easing.type: Easing.OutBack } }
                }
            }
        }
    }
}
