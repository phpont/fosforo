import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import QtQuick
import qs.core
import qs.parts

Scope {
    PolkitAgent { id: agent }
    LazyLoader {
        active: agent.isActive && !Ui.locked
        PanelWindow {
            id: win
            readonly property var flow: agent.flow
            WlrLayershell.namespace: "fosforo-auth"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#66000000"
            BackgroundEffect.blurRegion: Look.blur ? blurs : null
            Region { id: blurs; item: box; radius: Look.radius + 2 }
            Frame {
                id: box
                anchors.centerIn: parent
                width: 520
                title: "autorização"
                hints: "↵ confirmar ── esc cancelar"
                tone: win.flow?.failed || win.flow?.supplementaryIsError ? Look.alert : Look.accent
                focus: true
                Keys.onEscapePressed: win.flow?.cancelAuthenticationRequest()
                Column {
                    width: parent.width
                    spacing: 12
                    Tx { width: parent.width; text: win.flow?.message ?? ""; wrapMode: Text.Wrap }
                    Tx { width: parent.width; text: win.flow?.actionId ?? ""; color: Look.dim; px: Look.size - 3; elide: Text.ElideMiddle }
                    Field {
                        id: pw
                        width: parent.width
                        focus: true
                        secret: !(win.flow?.responseVisible ?? false)
                        hint: win.flow?.failed ? "senha errada, tente de novo" : "senha"
                        onAccepted: { win.flow.submit(text); clear(); }
                        Component.onCompleted: forceActiveFocus()
                    }
                }
            }
        }
    }
}
