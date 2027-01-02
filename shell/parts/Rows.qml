import Quickshell
import QtQuick
import qs.core

// Keyboard and mouse list used by every menu.
// Item: { key, icon, label, meta, right, on, tone, value, act(), slide(v), nudge(d), alt() }
// Rows are matched by key (label by default), so new data updates them in place instead of rebuilding the list.
ListView {
    id: root
    property var items: []
    property int rowHeight: 34
    property int headHeight: 28
    signal chosen(var item)
    readonly property var table: {
        const keys = [], map = {};
        items.forEach((it, i) => {
            let k = (it.head ? "#" + it.head : String(it.key ?? it.label));
            while (map[k]) k += "'";
            keys.push(k);
            map[k] = it;
        });
        return { keys: keys, map: map };
    }
    // contentHeight is only an estimate while scrolling.
    readonly property real full: items.reduce((h, it) => h + (it.head ? headHeight : rowHeight), 0)
    model: ScriptModel { values: root.table.keys }
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: false
    cacheBuffer: 2000
    implicitHeight: Math.min(full, 460)

    NumberAnimation { id: glide; target: root; property: "contentY"; duration: Look.ms(130); easing.type: Easing.OutCubic }
    onMovementStarted: glide.stop()
    function reveal() {
        glide.stop();
        const from = contentY;
        positionViewAtIndex(currentIndex, ListView.Contain);
        if (currentIndex <= 1) positionViewAtBeginning();
        const to = contentY;
        if (Math.abs(to - from) < 1) return;
        contentY = from;
        glide.to = to;
        glide.start();
    }
    function reset() { Qt.callLater(() => { glide.stop(); currentIndex = 0; settle(); positionViewAtBeginning(); }); }
    function skip(d) {
        if (count === 0) return;
        let i = currentIndex;
        do { i = (i + d + count) % count; } while (items[i]?.head && i !== currentIndex);
        currentIndex = i;
    }
    function step(d) { skip(d); reveal(); }
    function page(d) { for (let i = 0; i < 8; i++) if (d > 0 ? currentIndex < count - 1 : currentIndex > 1) skip(d); reveal(); }
    function run() { const it = items[currentIndex]; if (it && it.act) { it.act(); chosen(it); } }
    function nudge(it, d) { if (it.nudge) it.nudge(d); else it.slide(Math.max(0, Math.min(1, it.value + d * 0.05))); }
    function key(e) {
        const it = items[currentIndex];
        if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) step(1);
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) step(-1);
        else if (e.key === Qt.Key_PageDown) page(1);
        else if (e.key === Qt.Key_PageUp) page(-1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run();
        else if (e.key === Qt.Key_Right && it?.slide) nudge(it, 1);
        else if (e.key === Qt.Key_Left && it?.slide) nudge(it, -1);
        else return false;
        e.accepted = true;
        return true;
    }
    function settle() {
        if (currentIndex >= count || currentIndex < 0) currentIndex = 0;
        if (count && items[currentIndex]?.head) skip(1);
    }
    onCountChanged: Qt.callLater(settle)
    Component.onCompleted: Qt.callLater(settle)

    // Only a mouse that really moved picks a row, not a row that slid under it.
    property point mouse: Qt.point(-1, -1)
    function hover(p, i) {
        const known = mouse.x >= 0, moved = Math.abs(p.x - mouse.x) + Math.abs(p.y - mouse.y) >= 1;
        if (!known || moved) mouse = Qt.point(p.x, p.y);
        if (known && moved) currentIndex = i;
    }

    highlight: Item {
        z: 0
        width: root.width
        height: root.currentItem?.height ?? 0
        y: root.currentItem?.y ?? 0
        visible: !(root.items[root.currentIndex]?.head)
        Behavior on y { NumberAnimation { duration: Look.ms(110); easing.type: Easing.OutCubic } }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 6
            color: Look.alpha(Look.accent, 0.17)
            border.width: 1
            border.color: Look.alpha(Look.accent, 0.45)
        }
    }
    delegate: Item {
        id: row
        required property var modelData
        readonly property var it: root.table.map[modelData] ?? {}
        required property int index
        readonly property bool here: ListView.isCurrentItem && !it.head
        readonly property color tone: it.tone ?? Look.accent
        width: ListView.view.width
        height: it.head ? root.headHeight : root.rowHeight
        MouseArea {
            anchors.fill: parent
            enabled: !row.it.head
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: m => root.hover(mapToItem(null, m.x, m.y), row.index)
            onClicked: m => {
                root.currentIndex = row.index;
                if (m.button === Qt.RightButton) { if (row.it.alt) row.it.alt(); } else root.run();
            }
        }
        Tx {
            visible: !!row.it.head
            anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom; bottomMargin: 5 }
            text: row.it.head ?? ""
            color: Look.dim
            px: Look.size - 2
        }
        Row {
            visible: !row.it.head
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10
            Tx { text: "▸"; color: row.tone; opacity: row.here ? 1 : 0; width: 10; anchors.verticalCenter: parent.verticalCenter }
            Image {
                visible: !!row.it.image
                source: row.it.image ?? ""
                sourceSize: Qt.size(22, 22)
                width: visible ? 22 : 0; height: 22
                asynchronous: true
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx {
                visible: !!row.it.icon
                text: row.it.icon ?? ""
                color: row.it.on ? row.tone : Look.dim
                width: 20
                px: Look.size + 1
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx {
                text: row.it.label ?? ""
                color: row.it.on ? row.tone : Look.text
                elide: Text.ElideRight
                width: Math.min(implicitWidth, row.width - right.width - 90)
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx {
                text: row.it.meta ?? ""
                color: Look.dim
                px: Look.size - 2
                elide: Text.ElideRight
                width: Math.min(implicitWidth, Math.max(0, row.width - right.width - x - 40))
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Row {
            id: right
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 12
            Gauge {
                visible: row.it.value !== undefined
                value: row.it.value ?? 0
                tone: row.tone
                wheel: root.full <= root.height
                onMoved: v => { root.currentIndex = row.index; row.it.slide(v); }
                onNudged: d => root.nudge(row.it, d)
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx {
                visible: text !== ""
                text: row.it.right ?? ""
                width: row.it.value !== undefined ? Math.max(implicitWidth, Look.size * 4) : implicitWidth
                horizontalAlignment: Text.AlignRight
                color: row.it.rightTone ?? (row.here ? row.tone : Look.dim)
                px: Look.size - 1
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
