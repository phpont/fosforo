import QtQuick

// A line of light with a tail of characters. Everything that moves in fosforo uses it. Plain QtQuick, the login needs it.
Item {
    id: root
    property color tone: "#fd9566"
    property string mono: "monospace"
    property real px: 12
    property int rows: 5
    // The tail hangs below the line, or above it when flipped.
    property bool flip: false
    readonly property real step: Math.round(px * 1.05)
    height: 2
    function noise(a, b) { return Math.abs(Math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1; }
    Repeater {
        model: root.rows
        Text {
            required property int index
            y: root.flip ? -(index + 1) * root.step - 2 : index * root.step + 2
            width: root.width
            clip: true
            text: {
                const n = Math.ceil(root.width / (root.px * 0.6)) + 1, k = 1 - index / root.rows;
                let s = "";
                for (let i = 0; i < n; i++) s += root.noise(i, index + 1) < k * k
                    ? "·.:-=+*#%@"[Math.min(9, Math.floor(k * 7 + root.noise(index, i) * 3))]
                    : " ";
                return s;
            }
            color: root.tone
            opacity: 0.85 - 0.6 * index / root.rows
            font.family: root.mono
            font.pixelSize: root.px
            textFormat: Text.PlainText
        }
    }
    Rectangle { anchors.centerIn: parent; width: parent.width; height: 14; color: root.tone; opacity: 0.1 }
    Rectangle { anchors.centerIn: parent; width: parent.width; height: 6; color: root.tone; opacity: 0.25 }
    Rectangle { anchors.fill: parent; color: Qt.lighter(root.tone, 1.3) }
}
