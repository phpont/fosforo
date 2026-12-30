import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import qs.core
import qs.parts

PanelWindow {
    id: root
    visible: Alerts.popups.length > 0 && !Ui.locked
    WlrLayershell.namespace: "fosforo-toast"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    anchors { top: true; right: true }
    margins { top: 14; right: 12 }
    implicitWidth: 400
    implicitHeight: Math.max(1, col.implicitHeight)
    color: "transparent"
    mask: Region { item: col }
    BackgroundEffect.blurRegion: Look.blur ? blurs : null
    Region { id: blurs; item: col; radius: Look.radius + 2 }
    Column {
        id: col
        width: parent.width
        spacing: 8
        move: Transition { NumberAnimation { properties: "y"; duration: Look.ms(260); easing.type: Easing.OutCubic } }
        Repeater {
            model: ScriptModel { values: Alerts.popups }
            Toast {
                required property var modelData
                message: modelData
                width: col.width
                popup: true
            }
        }
    }
}
