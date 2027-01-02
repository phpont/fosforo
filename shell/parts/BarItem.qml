import QtQuick
import qs.core

Item {
    id: root
    property string icon: ""
    property string label: ""
    property color tone: Look.text
    property string panel: ""
    signal clicked(var mouse)
    signal scrolled(int d)
    implicitWidth: r.implicitWidth
    height: parent ? parent.height : 34
    Row {
        id: r
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Tx {
            visible: root.icon !== ""
            text: root.icon
            color: area.containsMouse || Ui.panel === root.panel && root.panel ? Look.accent : root.tone
            px: Look.size + 1
        }
        Tx { visible: root.label !== ""; text: root.label; color: area.containsMouse ? Look.accent : root.tone; px: Look.size - 1 }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.leftMargin: -6
        anchors.rightMargin: -6
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => { if (root.panel && m.button === Qt.LeftButton) Ui.toggle(root.panel); root.clicked(m); }
        readonly property Notch notch: Notch { onStep: d => root.scrolled(d) }
        onWheel: w => notch.feed(w)
    }
}
