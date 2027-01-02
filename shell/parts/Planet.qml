import QtQuick
import qs.core
import "../scene/art.js" as Art

Glow {
    id: root
    property real turn: 0
    font.family: Look.font
    px: 10
    lineHeight: 0.92
    Timer { interval: 90; repeat: true; running: root.visible && Look.lively; triggeredOnStart: true; onTriggered: root.turn += 0.07 }
    text: Art.planet(27, 13, 7.6, 4.3, turn)
}
