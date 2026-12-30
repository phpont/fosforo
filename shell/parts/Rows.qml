import QtQuick
import qs.core

// Keyboard and mouse list used by every menu.
// Item: { icon, label, meta, right, on, tone, value, act(), slide(v), alt() }
ListView {
    id: root
    property int rowHeight: 34
    signal chosen(var item)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: Look.ms(130)
    highlightResizeDuration: 0
    keyNavigationWraps: true
    cacheBuffer: 400
    implicitHeight: Math.min(contentHeight, 460)
    function step(d) {
        if (count === 0) return;
        let i = currentIndex;
        do { i = (i + d + count) % count; } while (model[i].head && i !== currentIndex);
        currentIndex = i;
    }
    function run() { const it = model[currentIndex]; if (it && it.act) { it.act(); chosen(it); } }
    function key(e) {
        const it = model[currentIndex];
        if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) step(1);
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) step(-1);
        else if (e.key === Qt.Key_PageDown) for (let i = 0; i < 8; i++) step(1);
        else if (e.key === Qt.Key_PageUp) for (let i = 0; i < 8; i++) step(-1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run();
        else if (e.key === Qt.Key_Right && it?.slide) it.slide(Math.min(1, it.value + 0.05));
        else if (e.key === Qt.Key_Left && it?.slide) it.slide(Math.max(0, it.value - 0.05));
        else return false;
        e.accepted = true;
        return true;
    }
    function settle() {
        if (currentIndex >= count || currentIndex < 0) currentIndex = 0;
        if (count && model[currentIndex]?.head) step(1);
    }
    onCountChanged: settle()
    onModelChanged: settle()
    Component.onCompleted: Qt.callLater(settle)

    highlight: Item {
        z: 0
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
        required property int index
        readonly property bool here: ListView.isCurrentItem && !modelData.head
        readonly property color tone: modelData.tone ?? Look.accent
        width: ListView.view.width
        height: modelData.head ? 28 : root.rowHeight
        MouseArea {
            anchors.fill: parent
            enabled: !row.modelData.head
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: root.currentIndex = row.index
            onClicked: m => {
                root.currentIndex = row.index;
                if (m.button === Qt.RightButton) { if (row.modelData.alt) row.modelData.alt(); } else root.run();
            }
        }
        Tx {
            visible: !!row.modelData.head
            anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom; bottomMargin: 5 }
            text: row.modelData.head ?? ""
            color: Look.dim
            px: Look.size - 2
        }
        Row {
            visible: !row.modelData.head
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10
            Tx { text: "▸"; color: row.tone; opacity: row.here ? 1 : 0; width: 10; anchors.verticalCenter: parent.verticalCenter }
            Image {
                visible: !!row.modelData.image
                source: row.modelData.image ?? ""
                sourceSize: Qt.size(22, 22)
                width: visible ? 22 : 0; height: 22
                asynchronous: true
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx { visible: !!row.modelData.icon; text: row.modelData.icon ?? ""; color: row.modelData.on ? row.tone : Look.dim; width: 20; px: Look.size + 1; anchors.verticalCenter: parent.verticalCenter }
            Tx {
                text: row.modelData.label ?? ""
                color: row.modelData.on ? row.tone : Look.text
                elide: Text.ElideRight
                width: Math.min(implicitWidth, row.width - right.width - 90)
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx { text: row.modelData.meta ?? ""; color: Look.dim; px: Look.size - 2; elide: Text.ElideRight; width: Math.min(implicitWidth, Math.max(0, row.width - right.width - x - 40)); anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            id: right
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 12
            Gauge {
                visible: row.modelData.value !== undefined
                value: row.modelData.value ?? 0
                tone: row.tone
                onMoved: v => row.modelData.slide(v)
                anchors.verticalCenter: parent.verticalCenter
            }
            Tx { visible: text !== ""; text: row.modelData.right ?? ""; color: row.modelData.rightTone ?? (row.here ? row.tone : Look.dim); px: Look.size - 1; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
