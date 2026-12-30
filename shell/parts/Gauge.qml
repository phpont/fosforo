import QtQuick
import qs.core

// ████████░░░░ that can be clicked, dragged and scrolled.
Item {
    id: root
    property real value: 0
    property int cells: 20
    property color tone: Look.accent
    property bool live: true
    property bool wheel: true
    // While held, the hand wins over whatever the system reports back.
    property real held: -1
    readonly property real shown: held >= 0 ? held : value
    signal moved(real v)
    signal nudged(int d)
    implicitWidth: cells * 9
    implicitHeight: 14
    Row {
        spacing: 2
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.cells
            Rectangle {
                required property int index
                readonly property bool on: index < Math.round(root.shown * root.cells)
                width: 7
                height: area.pressed ? 14 : 12
                anchors.verticalCenter: parent.verticalCenter
                radius: 1.5
                color: on ? root.tone : Look.alpha(Look.dim, 0.22)
                Behavior on color { enabled: !area.pressed; ColorAnimation { duration: Look.ms(140) } }
            }
        }
    }
    Timer { id: letGo; interval: 300; onTriggered: root.held = -1 }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -9
        enabled: root.live
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function put(x) {
            const v = Math.max(0, Math.min(1, (x - 9) / root.width));
            if (v === root.held) return;
            root.held = v;
            root.moved(v);
        }
        onPressed: m => { letGo.stop(); put(m.x); }
        onPositionChanged: m => { if (pressed) put(m.x); }
        onReleased: letGo.restart()
        onCanceled: letGo.restart()
        readonly property Notch notch: Notch { onStep: d => root.nudged(d) }
        onWheel: w => { if (root.wheel) notch.feed(w); else w.accepted = false; }
    }
}
