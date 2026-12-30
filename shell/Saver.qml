import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.saver

// Over the desktop. When the screen is locked, Lock.qml shows it instead.
LazyLoader {
    required property var modelData
    active: Ui.saver && !Ui.locked
    PanelWindow {
        screen: modelData
        WlrLayershell.namespace: "fosforo-saver"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        Show { anchors.fill: parent; focus: true; onWake: Ui.wake() }
    }
}
