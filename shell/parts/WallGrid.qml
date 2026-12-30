import QtQuick
import qs.core

GridView {
    id: root
    property string current: ""
    property int columns: 4
    signal pick(var item)
    clip: true
    cellWidth: Math.floor(width / columns)
    cellHeight: Math.round(cellWidth * 0.5625) + 4
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationWraps: true
    function key(e) {
        if (e.key === Qt.Key_Right) moveCurrentIndexRight();
        else if (e.key === Qt.Key_Left) moveCurrentIndexLeft();
        else if (e.key === Qt.Key_Down) moveCurrentIndexDown();
        else if (e.key === Qt.Key_Up) moveCurrentIndexUp();
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && currentIndex >= 0 && count) pick(model[currentIndex]);
        else if (e.key === Qt.Key_Escape) Ui.close();
        else return false;
        e.accepted = true;
        return true;
    }
    delegate: Item {
        id: cell
        required property var modelData
        required property int index
        readonly property bool here: GridView.isCurrentItem
        readonly property bool live: root.current !== "" && modelData.path === root.current
        width: root.cellWidth
        height: root.cellHeight
        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 8
            color: Look.surface
            border.width: cell.here ? 2 : 1
            border.color: cell.here ? Look.accent : cell.live ? Look.accent2 : Look.alpha(Look.line, 0.6)
            Image {
                anchors.fill: parent
                anchors.margins: 3
                source: cell.modelData.thumb
                sourceSize: Qt.size(320, 0)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                clip: true
                opacity: status === Image.Ready ? (cell.here ? 1 : 0.78) : 0
                Behavior on opacity { NumberAnimation { duration: Look.ms(220) } }
            }
            Rectangle {
                visible: cell.live
                anchors { left: parent.left; bottom: parent.bottom; margins: 7 }
                width: tag.implicitWidth + 12; height: 20; radius: 5; color: Look.accent
                Tx { id: tag; anchors.centerIn: parent; text: "em uso"; color: Look.onAccent; px: Look.size - 3 }
            }
        }
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.currentIndex = cell.index; onClicked: root.pick(cell.modelData) }
    }
}
