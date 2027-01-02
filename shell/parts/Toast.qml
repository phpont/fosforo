import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.core

Frame {
    id: root
    property var message: null
    property bool popup: false
    property bool here: false
    property string app: ""
    property string head: ""
    property string text: ""
    property string art: ""
    property bool critical: false
    title: app || "notice"
    tone: critical ? Look.alert : here || popup ? Look.accent : Look.line
    draw: popup
    pad: 18
    implicitHeight: row.implicitHeight + 44
    onMessageChanged: if (message) {
        app = (message.appName || "notice").toLowerCase();
        head = message.summary;
        text = message.body;
        art = message.image || (message.appIcon ? Quickshell.iconPath(message.appIcon, true) : "");
        critical = message.urgency === NotificationUrgency.Critical;
    }
    Row {
        id: row
        width: parent.width
        spacing: 12
        Image {
            visible: root.art !== "" && status === Image.Ready
            source: root.art
            sourceSize: Qt.size(44, 44)
            width: visible ? 44 : 0; height: 44
            fillMode: Image.PreserveAspectCrop
        }
        Column {
            width: parent.width - 60
            spacing: 4
            Tx { width: parent.width; text: root.head; font.bold: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            Tx {
                visible: text !== ""
                width: parent.width
                text: root.text
                color: Look.dim
                px: Look.size - 1
                wrapMode: Text.Wrap
                maximumLineCount: root.popup ? 3 : 6
                elide: Text.ElideRight
            }
            Row {
                visible: (root.message?.actions.length ?? 0) > 0
                spacing: 8
                topPadding: 4
                Repeater {
                    model: root.message?.actions ?? []
                    Rectangle {
                        required property var modelData
                        width: lab.implicitWidth + 18; height: 24; radius: 6
                        color: h.containsMouse ? Look.accent : Look.alpha(Look.accent, 0.15)
                        Tx {
                            id: lab
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            px: Look.size - 2
                            color: h.containsMouse ? Look.onAccent : Look.accent
                        }
                        MouseArea { id: h; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData.invoke() }
                    }
                }
            }
        }
    }
    MouseArea {
        z: -1
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { if (m.button === Qt.RightButton) root.message?.dismiss(); else Alerts.hide(root.message); }
    }
    HoverHandler { id: hover }
    Timer {
        running: root.popup && !root.critical && !hover.hovered
        interval: root.message && root.message.expireTimeout > 0 ? Math.max(2500, root.message.expireTimeout) : 6000
        onTriggered: Alerts.hide(root.message)
    }
}
