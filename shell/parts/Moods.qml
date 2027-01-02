import Quickshell
import QtQuick
import qs.core

Row {
    id: root
    readonly property var names: ["faithful", "neon", "phosphor", "duotone", "mist", "amber"]
    function pick(i) { if (i >= 0 && i < names.length) Quickshell.execDetached([Look.repo + "/bin/fosforo", "mood", names[i]]); }
    spacing: 8
    Repeater {
        model: root.names
        Rectangle {
            required property string modelData
            required property int index
            readonly property bool on: Look.get("mood") === modelData
            width: t.implicitWidth + 20; height: 26; radius: 6
            color: on ? Look.accent : h.containsMouse ? Look.alpha(Look.accent, 0.18) : Look.alpha(Look.raised, 0.6)
            Tx {
                id: t
                anchors.centerIn: parent
                text: "F" + (parent.index + 1) + " " + parent.modelData
                px: Look.size - 1
                color: parent.on ? Look.onAccent : Look.text
            }
            MouseArea {
                id: h
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pick(parent.index)
            }
        }
    }
}
