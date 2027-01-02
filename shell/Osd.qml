import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts

PanelWindow {
    id: root
    property bool shown: false
    visible: shown || fade.running
    WlrLayershell.namespace: "fosforo-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 90
    implicitWidth: 400
    implicitHeight: 64
    color: "transparent"
    mask: Region {}
    BackgroundEffect.blurRegion: Look.blur && shown ? blurs : null
    Region { id: blurs; item: box; radius: Look.radius + 2 }
    Connections { target: Ui; function onPulse() { if (!root.shown) box.play(); root.shown = true; hide.restart(); } }
    Timer { id: hide; interval: 1400; onTriggered: root.shown = false }
    Frame {
        id: box
        anchors.fill: parent
        draw: false
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { id: fade; duration: Look.ms(180) } }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Glow { text: Ui.osd?.icon ?? ""; font.family: Look.font; px: 22; width: 26 }
            Gauge { value: Ui.osd?.value ?? 0; cells: 28; live: false; anchors.verticalCenter: parent.verticalCenter }
            Tx {
                text: Ui.osd?.label ?? ""
                color: Look.accent
                width: 44
                horizontalAlignment: Text.AlignRight
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
