import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import qs.core

// The wallpaper itself. A blurred copy fills the overview.
PanelWindow {
    id: root
    required property var modelData
    property bool backdrop: false
    screen: modelData
    WlrLayershell.namespace: backdrop ? "fosforo-backdrop" : "fosforo-wall"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Look.bg
    mask: Region {}

    property bool flip: false
    readonly property string source: Look.wallpaper
    onSourceChanged: load()
    Component.onCompleted: load()
    function load() {
        if (!source) return;
        const next = flip ? a : b;
        next.source = "file://" + source.split("/").map(encodeURIComponent).join("/");
    }
    function show(img) {
        if (img !== (flip ? a : b)) return;
        flip = !flip;
        if (Look.motion > 0) fade.restart(); else fade.complete();
    }
    component Pic: Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: root.backdrop ? Qt.size(480, 270) : Qt.size(root.width * root.devicePixelRatio, 0)
        onStatusChanged: if (status === Image.Ready) root.show(this)
    }
    Item {
        id: stack
        anchors.fill: parent
        Pic { id: a; opacity: 1; z: root.flip ? 0 : 1 }
        Pic { id: b; opacity: 0; z: root.flip ? 1 : 0 }
        layer.enabled: root.backdrop
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 48; brightness: -0.18 }
    }
    ParallelAnimation {
        id: fade
        NumberAnimation { target: root.flip ? b : a; property: "opacity"; from: 0; to: 1; duration: Look.ms(900); easing.type: Easing.InOutCubic }
        NumberAnimation { target: root.flip ? b : a; property: "scale"; from: 1.05; to: 1; duration: Look.ms(1200); easing.type: Easing.OutCubic }
        onFinished: {
            const top = root.flip ? b : a, old = root.flip ? a : b;
            top.opacity = 1; top.scale = 1;
            old.opacity = 0; old.source = "";
        }
    }
}
