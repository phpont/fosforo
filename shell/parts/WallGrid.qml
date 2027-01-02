import Quickshell
import QtQuick
import qs.core

GridView {
    id: root
    property string current: ""
    property int columns: 4
    property var items: []
    signal pick(var item)
    readonly property var table: {
        const keys = [], map = {};
        items.forEach(it => {
            const k = "k" + (it.path || it.id);
            if (!map[k]) keys.push(k);
            map[k] = it;
        });
        return { keys: keys, map: map };
    }
    model: ScriptModel { values: root.table.keys }
    highlightFollowsCurrentItem: false
    NumberAnimation { id: glide; target: root; property: "contentY"; duration: Look.ms(160); easing.type: Easing.OutCubic }
    onMovementStarted: glide.stop()
    function reveal() {
        glide.stop();
        const from = contentY;
        positionViewAtIndex(currentIndex, GridView.Contain);
        const to = contentY;
        if (Math.abs(to - from) < 1) return;
        contentY = from;
        glide.to = to;
        glide.start();
    }
    function reset() { Qt.callLater(() => { glide.stop(); currentIndex = 0; positionViewAtBeginning(); }); }
    property point mouse: Qt.point(-1, -1)
    function hover(p, i) {
        const known = mouse.x >= 0, moved = Math.abs(p.x - mouse.x) + Math.abs(p.y - mouse.y) >= 1;
        if (!known || moved) mouse = Qt.point(p.x, p.y);
        if (known && moved) currentIndex = i;
    }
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
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && currentIndex >= 0 && count) pick(table.map[table.keys[currentIndex]]);
        else if (e.key === Qt.Key_Escape) Ui.close();
        else return false;
        reveal();
        e.accepted = true;
        return true;
    }
    delegate: Item {
        id: cell
        required property var modelData
        readonly property var it: root.table.map[modelData] ?? {}
        required property int index
        readonly property bool here: GridView.isCurrentItem
        readonly property bool live: root.current !== "" && it.path === root.current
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
                source: cell.it.thumb ?? ""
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
                Tx { id: tag; anchors.centerIn: parent; text: "in use"; color: Look.onAccent; px: Look.size - 3 }
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: m => root.hover(mapToItem(null, m.x, m.y), cell.index)
            onClicked: root.pick(cell.it)
        }
    }
}
