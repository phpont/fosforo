import QtQuick

// Only plain QtQuick here: the login screen has to survive Qt and Quickshell updates.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: tone("bg", "#190a03")
    property string note: ""
    property bool busy: false
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string sessionName: ""
    property string user: userModel.lastUser
    function tone(k, d) { return config[k] ? config[k] : d; }
    readonly property color accent: tone("accent", "#fd9566")
    readonly property color ink: tone("text", "#f7dfd5")
    readonly property color dim: tone("dim", "#ba998b")
    readonly property color alert: tone("alert", "#f66d67")
    readonly property real unit: Math.max(0.7, Math.min(width / 1920, height / 1080))

    FontLoader { id: mono; source: "BlexMonoNerdFontMono-Regular.ttf" }
    FontLoader { id: pixel; source: "DepartureMonoNerdFontMono-Regular.otf" }

    function submit() {
        if (busy || user === "") return;
        busy = true;
        note = "";
        sddm.login(user, pw.text, session);
        pw.text = "";
        stuck.restart();
    }
    function turn(d) { const n = sessionModel.rowCount(); if (n > 0) session = (session + d + n) % n; }
    // Never leave the field locked if the daemon does not answer.
    Timer { id: stuck; interval: 15000; onTriggered: root.busy = false }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; root.note = "senha errada"; shake.start(); pw.forceActiveFocus(); }
        function onLoginSucceeded() { root.note = "entrando"; }
        function onInformationMessage(message) { root.note = message; }
    }

    component Mono: Text { font.family: mono.name; font.pixelSize: 15 * root.unit; color: root.ink }
    component Tube: ShaderEffect {
        property real amount: 0.2
        property real sweep: 1
        property real radius: 0
        property vector2d size: Qt.vector2d(width, height)
        property color tint: root.accent
        fragmentShader: "tube.frag.qsb"
        NumberAnimation on sweep { from: 0; to: 1; duration: 1100 }
    }
    component Box: Rectangle {
        id: b
        property string title: ""
        property string side: ""
        property color line: root.accent
        radius: 14
        color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.84)
        border.width: 1
        border.color: Qt.rgba(line.r, line.g, line.b, 0.16)
        Tube { anchors.fill: parent; radius: 14 }
        Rectangle { anchors.fill: parent; anchors.margins: 7; radius: 9; color: "transparent"; border.width: 1; border.color: Qt.rgba(b.line.r, b.line.g, b.line.b, 0.62) }
        Rectangle { x: 24; y: 4; width: cap.width + 14; height: 8; color: root.color; visible: b.title !== "" }
        Text { id: cap; x: 31; y: 8 - height / 2; text: b.title; font.family: pixel.name; font.pixelSize: 15 * root.unit; color: b.line }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 24; y: 4; width: tail.width + 14; height: 8; color: root.color; visible: b.side !== "" }
        Mono { id: tail; anchors.right: parent.right; anchors.rightMargin: 31; y: 8 - height / 2; text: b.side; color: root.dim; font.pixelSize: 13 * root.unit }
    }
    component Digit: Grid {
        id: g
        property string ch: "0"
        readonly property var map: ({ "0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001", "8": "111101111101111", "9": "111101111001111" })
        readonly property bool colon: ch === ":"
        readonly property real cell: 23 * root.unit
        columns: colon ? 1 : 3
        spacing: cell * 0.14
        Repeater {
            model: g.colon ? 5 : 15
            Rectangle {
                required property int index
                width: g.cell; height: g.cell; radius: g.cell * 0.16
                color: root.accent
                opacity: (g.colon ? index % 2 === 1 : g.map[g.ch]?.[index] === "1") ? 1 : 0.07
                Behavior on opacity { NumberAnimation { duration: 380 } }
            }
        }
    }
    component Key: Rectangle {
        id: k
        property string label: ""
        signal hit
        width: kt.width + 26 * root.unit
        height: 34 * root.unit
        radius: 9
        activeFocusOnTab: true
        readonly property bool on: activeFocus || ma.containsMouse
        color: on ? root.accent : Qt.rgba(root.color.r, root.color.g, root.color.b, 0.8)
        border.width: 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.4)
        Mono { id: kt; anchors.centerIn: parent; text: k.label; color: k.on ? root.tone("onAccent", "#190a03") : root.ink; font.pixelSize: 14 * root.unit }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.hit() }
        Keys.onReturnPressed: k.hit()
        Keys.onSpacePressed: k.hit()
    }

    Image {
        anchors.fill: parent
        source: config.background ? "file://" + config.background : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }
    Tube { anchors.fill: parent }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    property date now: new Date()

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

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -20
        spacing: 34 * root.unit
        Box {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 560 * root.unit
            height: 244 * root.unit
            title: "fósforo"
            side: root.user
            Column {
                anchors.centerIn: parent
                spacing: 20 * root.unit
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 23 * root.unit
                    readonly property string clock: Qt.formatTime(root.now, "HH:mm")
                    Repeater { model: 5; Digit { required property int index; ch: parent.clock[index] ?? "0" } }
                }
                Mono { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("pt_BR").toString(root.now, "dddd, d 'de' MMMM"); font.pixelSize: 16 * root.unit }
            }
        }
        Box {
            id: box
            anchors.horizontalCenter: parent.horizontalCenter
            width: 420 * root.unit
            height: 80 * root.unit
            title: root.busy ? "verificando" : root.note || (keyboard.capsLock ? "caps lock ligado" : "senha")
            line: root.note === "senha errada" ? root.alert : root.accent
            Mono { id: arrow; anchors.verticalCenter: parent.verticalCenter; x: 26; text: "▸"; color: root.accent }
            TextInput {
                id: pw
                anchors { left: arrow.right; leftMargin: 12; right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                focus: true
                echoMode: TextInput.Password
                passwordCharacter: "█"
                enabled: !root.busy
                clip: true
                font.family: mono.name
                font.pixelSize: 16 * root.unit
                color: root.ink
                selectionColor: root.accent
                onTextEdited: root.note = ""
                onAccepted: root.submit()
                onEnabledChanged: if (enabled) forceActiveFocus()
                cursorDelegate: Rectangle { width: 9 * root.unit; color: root.accent; SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 0.15; duration: 500 } NumberAnimation { to: 1; duration: 500 } } }
                Keys.onUpPressed: root.turn(-1)
                Keys.onDownPressed: root.turn(1)
                Mono { visible: pw.text === ""; x: 14 * root.unit; anchors.verticalCenter: parent.verticalCenter; text: "digite para entrar"; color: root.dim }
            }
        }
    }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 14; duration: 50 }
        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: -14; duration: 90 }
        NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 0; duration: 70 }
    }

    Row {
        anchors { left: parent.left; bottom: parent.bottom; margins: 28 * root.unit }
        spacing: 10
        Key { label: "◂ " + (root.sessionName || "sessão") + " ▸"; onHit: root.turn(1) }
        Mono { anchors.verticalCenter: parent.verticalCenter; text: "↑↓ troca a sessão"; color: root.dim; font.pixelSize: 13 * root.unit }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 28 * root.unit }
        spacing: 10
        Key { label: "suspender"; visible: sddm.canSuspend; onHit: sddm.suspend() }
        Key { label: "reiniciar"; visible: sddm.canReboot; onHit: sddm.reboot() }
        Key { label: "desligar"; visible: sddm.canPowerOff; onHit: sddm.powerOff() }
    }
    Component.onCompleted: { if (!user && userModel.count > 0) user = userModel.data(userModel.index(0, 0), Qt.UserRole + 1) ?? ""; pw.forceActiveFocus(); }
}
