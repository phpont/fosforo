import QtQuick

// The tube turning on and off: two halves that part from a bright line in the middle.
Item {
    id: root
    property real gap: 1
    property bool solid: true
    property color bg: "#190a03"
    property alias tone: up.tone
    property alias mono: up.mono
    property real px: 12
    visible: gap < 1
    clip: true
    readonly property real half: height / 2 * (1 - gap)
    Rectangle { visible: root.solid; width: parent.width; height: root.half; color: root.bg }
    Rectangle { visible: root.solid; width: parent.width; height: root.half; y: parent.height - height; color: root.bg }
    Beam { id: up; width: parent.width; y: root.half - 2; flip: true; px: root.px; opacity: root.solid ? 1 : 1 - root.gap }
    Beam { width: parent.width; y: parent.height - root.half; tone: up.tone; mono: up.mono; px: root.px; opacity: up.opacity }
}
