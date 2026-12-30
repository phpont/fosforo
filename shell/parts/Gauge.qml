import QtQuick
import qs.core

// ████████░░░░ that can be clicked, dragged and scrolled.
Item {
    id: root
    property real value: 0
    property int cells: 20
    property color tone: Look.accent
    property bool live: true
    signal moved(real v)
    implicitWidth: cells * 9
    implicitHeight: 14
    Row {
        spacing: 2
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.cells
            Rectangle {
                required property int index
                readonly property bool on: index < Math.round(root.value * root.cells)
                width: 7
                height: 12
                radius: 1.5
                color: on ? root.tone : Look.alpha(Look.dim, 0.22)
                Behavior on color { ColorAnimation { duration: Look.ms(140) } }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.live
        cursorShape: Qt.PointingHandCursor
        function put(x) { root.moved(Math.max(0, Math.min(1, (x - 4) / root.width))); }
        onPressed: m => put(m.x)
        onPositionChanged: m => put(m.x)
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
