import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts

// One surface for every menu: only one can be open at a time.
PanelWindow {
    id: root
    property string shown: ""
    readonly property bool open: Ui.panel !== ""
    readonly property var item: loader.item
    screen: Quickshell.screens.find(s => s.name === Wm.output) ?? Quickshell.screens[0]
    visible: open || shown !== ""
    WlrLayershell.namespace: "fosforo-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    BackgroundEffect.blurRegion: Look.blur && open && item ? blurs : null
    Region { id: blurs; item: loader; radius: Look.radius + 2 }

    Connections {
        target: Ui
        function onPanelChanged() {
            if (Ui.panel) { gone.stop(); root.shown = Ui.panel; } else gone.restart();
        }
    }
    Timer { id: gone; interval: Look.ms(170) + 10; onTriggered: root.shown = "" }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.open && loader.item?.spot === "center" ? 0.28 : 0
        Behavior on opacity { NumberAnimation { duration: Look.ms(200) } }
    }
    MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    Loader {
        id: loader
        focus: true
        source: root.shown ? "panels/" + root.shown[0].toUpperCase() + root.shown.slice(1) + ".qml" : ""
        readonly property bool side: item?.spot === "side"
        x: side ? root.width - (item?.implicitWidth ?? 0) - 12 : Math.round((root.width - (item?.implicitWidth ?? 0)) / 2)
        y: side ? 52 : Math.max(52, (root.height - height) * 0.42)
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
        transformOrigin: side ? Item.TopRight : Item.Center
        Behavior on opacity { NumberAnimation { duration: Look.ms(170); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Look.ms(200); easing.type: Easing.OutBack } }
        Keys.onEscapePressed: Ui.close()
        MouseArea { anchors.fill: parent; z: -1 }
    }
}
