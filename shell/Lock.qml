import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Effects
import qs.core
import qs.parts

Scope {
    id: root
    property bool busy: false
    property string error: ""
    property string typed: ""
    signal wrong

    function submit(t) {
        if (busy || t === "") return;
        typed = t;
        busy = true;
        error = "";
        if (!pam.start()) { busy = false; error = "PAM não respondeu"; wrong(); }
    }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) { respond(root.typed); root.typed = ""; }
        onCompleted: r => {
            root.busy = false;
            root.typed = "";
            if (r === PamResult.Success) { root.error = ""; Ui.locked = false; }
            else { root.error = "senha errada"; root.wrong(); }
        }
        onError: { root.busy = false; root.error = "erro no PAM"; root.wrong(); }
    }
    WlSessionLock {
        locked: Ui.locked
        WlSessionLockSurface {
            id: face
            color: Look.bg
            Image {
                id: pic
                anchors.fill: parent
                source: Look.wallpaper ? "file://" + Look.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
                sourceSize: Qt.size(960, 0)
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: pic
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 40
                blur: intro
                brightness: -0.22 * intro
                property real intro: 1
                NumberAnimation on intro { from: 0; to: 1; duration: Look.ms(600); easing.type: Easing.OutCubic }
            }
            ShaderEffect {
                anchors.fill: parent
                visible: Look.scanlines > 0
                property real amount: Look.scanlines * 0.5
                property real sweep: 1
                property real radius: 0
                property vector2d size: Qt.vector2d(width, height)
                property color tint: Look.accent
                fragmentShader: "shaders/tube.frag.qsb"
                NumberAnimation on sweep { from: 0; to: 1; duration: Look.ms(1100) }
            }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -20
                spacing: 34
                Frame {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 560
                    height: 244
                    title: "fósforo"
                    note: Quickshell.env("USER") ?? ""
                    Column {
                        anchors.centerIn: parent
                        spacing: 20
                        Digits { value: Qt.formatDateTime(clock.date, "HH:mm"); cell: 23; anchors.horizontalCenter: parent.horizontalCenter }
                        Tx { text: Qt.locale("pt_BR").toString(clock.date, "dddd, d 'de' MMMM"); color: Look.text; px: Look.size + 2; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Frame {
                    id: box
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 420
                    height: 80
                    title: root.busy ? "verificando" : root.error || "senha"
                    tone: root.error ? Look.alert : Look.accent
                    Field {
                        id: pw
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        secret: true
                        focus: true
                        enabled: !root.busy
                        hint: "digite para entrar"
                        onAccepted: { root.submit(text); clear(); }
                        Component.onCompleted: forceActiveFocus()
                        onEnabledChanged: if (enabled) forceActiveFocus()
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 14; duration: 50 }
                        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: -14; duration: 90 }
                        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 0; duration: 70 }
                    }
                    Connections { target: root; function onWrong() { shake.start(); } }
                }
            }
            Tx {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 34 }
                visible: UPower.displayDevice?.isLaptopBattery ?? false
                text: "bateria " + Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%" + (UPower.onBattery ? "" : " ── carregando")
                color: Look.text
            }
        }
    }
}
