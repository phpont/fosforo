import QtQuick
import qs.core

// Big clock drawn with blocks.
Row {
    id: root
    property string value: ""
    property real cell: 10
    property color tone: Look.accent
    readonly property var glyphs: ({
        "0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
        "4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001",
        "8": "111101111101111", "9": "111101111001111", ":": "010", "-": "000000111000000", "°": "111101111000000" })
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
                    readonly property bool on: parent.colon ? index % 2 === 1 : (root.glyphs[parent.ch] ?? "")[index] === "1"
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
