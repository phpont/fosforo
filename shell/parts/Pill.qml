import QtQuick
import qs.core

Rectangle {
    id: root
    default property alias content: row.data
    property alias spacing: row.spacing
    implicitHeight: 34
    implicitWidth: row.implicitWidth + 26
    radius: Look.radius
    color: Look.glass
    border.width: 1
    border.color: Look.alpha(Look.accent, 0.38)
    Behavior on implicitWidth { NumberAnimation { duration: Look.ms(220); easing.type: Easing.OutCubic } }
    clip: true
    Row { id: row; anchors.centerIn: parent; height: parent.height; spacing: 14 }
}
