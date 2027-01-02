import QtQuick

// Only plain QtQuick here: the login screen has to survive Qt and Quickshell updates.
Item {
    id: root
    width: 1920
    height: 1080
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string sessionName: ""
    property string user: userModel.lastUser
    function tone(k, d) { return config[k] ? config[k] : d; }
    function turn(d) { const n = sessionModel.rowCount(); if (n > 0) session = (session + d + n) % n; }

    FontLoader { id: mono; source: "BlexMonoNerdFontMono-Regular.ttf" }
    FontLoader { id: pixel; source: "DepartureMonoNerdFontMono-Regular.otf" }

    // Never leave the field locked if the daemon does not answer.
    Timer { id: stuck; interval: 15000; onTriggered: scene.busy = false }
    Connections {
        target: sddm
        function onLoginFailed() { stuck.stop(); scene.error = "wrong password"; scene.wrong(); scene.busy = false; scene.focusField(); }
        function onLoginSucceeded() { stuck.stop(); scene.status = "logging in"; scene.leave(); }
        function onInformationMessage(message) { scene.error = message; }
    }
    Repeater {
        model: sessionModel
        Item {
            required property int index
            required property string name
            readonly property bool here: index === root.session
            onHereChanged: if (here) root.sessionName = name
            Component.onCompleted: if (here) root.sessionName = name
        }
    }
    component Key: Rectangle {
        id: k
        property string label: ""
        signal hit
        width: kt.width + 26 * scene.unit
        height: 34 * scene.unit
        radius: 9
        activeFocusOnTab: true
        readonly property bool on: activeFocus || ma.containsMouse
        color: on ? scene.accent : scene.fade(scene.bg, 0.75)
        border.width: 1
        border.color: scene.fade(scene.accent, 0.45)
        Text {
            id: kt
            anchors.centerIn: parent
            text: k.label
            font.family: mono.name
            font.pixelSize: 14 * scene.unit
            color: k.on ? root.tone("onAccent", "#190a03") : scene.ink
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: scene.wake()
            onClicked: { k.hit(); scene.focusField(); }
        }
        Keys.onReturnPressed: k.hit()
        Keys.onSpacePressed: k.hit()
        onActiveFocusChanged: scene.wake()
    }
    Scene {
        id: scene
        anchors.fill: parent
        focus: true
        bg: root.tone("bg", "#190a03")
        ink: root.tone("text", "#f7dfd5")
        dim: root.tone("dim", "#ba998b")
        accent: root.tone("accent", "#fd9566")
        accent2: root.tone("accent2", "#e6c27a")
        alert: root.tone("alert", "#f66d67")
        mono: mono.name
        pixel: pixel.name
        picture: config.background ? "file://" + config.background : ""
        who: (root.user || "?") + (sddm.hostName ? "@" + sddm.hostName : "")
        forecast: root.tone("forecast", "")
        status: "waiting for login"
        warning: keyboard.capsLock ? "caps lock is on" : ""
        onSubmit: t => {
            if (root.user === "") { busy = false; error = "no user found"; return; }
            stuck.restart();
            sddm.login(root.user, t, root.session);
        }
        onArrow: d => root.turn(d)
        Row {
            spacing: 10
            Key { label: "◂ " + (root.sessionName || "session") + " ▸"; onHit: root.turn(1) }
            Key { label: "suspend"; visible: sddm.canSuspend; onHit: sddm.suspend() }
            Key { label: "reboot"; visible: sddm.canReboot; onHit: sddm.reboot() }
            Key { label: "shut down"; visible: sddm.canPowerOff; onHit: sddm.powerOff() }
        }
    }
    Component.onCompleted: {
        if (!user && userModel.count > 0) user = userModel.data(userModel.index(0, 0), Qt.UserRole + 1) ?? "";
        scene.focusField();
    }
}
