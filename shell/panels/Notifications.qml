import Quickshell
import QtQuick
import qs.core
import qs.parts

Sheet {
    spot: "side"
    implicitWidth: 460
    implicitHeight: Math.min(720, 116 + (Alerts.all.length ? view.contentHeight : 60))
    title: "notifications"
    note: String(Alerts.all.length)
    hints: "↑↓ move ── del dismiss ── c clear ── s silence"
    Component.onCompleted: view.forceActiveFocus()
    Tx {
        text: Alerts.dnd ? "󰂛 silenced" : "󰂚 listening"
        color: Alerts.dnd ? Look.warn : Look.dim
        px: Look.size - 1
        MouseArea { anchors.fill: parent; onClicked: Alerts.dnd = !Alerts.dnd }
    }
    Tx { visible: !Alerts.all.length; text: "nothing here"; color: Look.dim; anchors.centerIn: parent; anchors.verticalCenterOffset: 12 }
    ListView {
        id: view
        anchors { fill: parent; topMargin: 30 }
        focus: true
        clip: true
        spacing: 8
        model: ScriptModel { values: Alerts.all }
        cacheBuffer: 4000
        delegate: Toast {
            required property var modelData
            message: modelData
            width: view.width
            glass: false
            here: ListView.isCurrentItem
        }
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Delete) Alerts.all[currentIndex]?.dismiss();
            else if (e.key === Qt.Key_C) Alerts.clear();
            else if (e.key === Qt.Key_S) Alerts.dnd = !Alerts.dnd;
            else return;
            e.accepted = true;
        }
    }
}
