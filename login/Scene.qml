import QtQuick
import "sky.js" as Codes

// The screen saver shared by the lock (shell/Lock.qml) and the login (Main.qml).
// Only plain QtQuick here: it has to survive Qt and Quickshell updates.
Item {
    id: root
    property color bg: "#190a03"
    property color ink: "#f7dfd5"
    property color dim: "#ba998b"
    property color accent: "#fd9566"
    property color accent2: "#e6c27a"
    property color alert: "#f66d67"
    property string mono: "monospace"
    property string pixel: mono
    property url picture: ""
    property string who: ""
    property string status: ""
    property string error: ""
    property string warning: ""
    property bool busy: false
    property bool lively: true
    // [{ name, value 0..1 or undefined, text, tone }]
    property var gauges: []
    property string playing: ""
    property string forecast: ""
    readonly property var weather: Codes.pick(forecast, now.getTime())
    default property alias extra: tools.data
    signal submit(string text)
    property bool moves: true
    // Closes the tube. The caller decides when to leave.
    function leave() { if (moves) shut.restart(); }
    signal arrow(int d)

    readonly property real unit: Math.max(0.6, Math.min(width / 1920, height / 1080))
    readonly property bool asking: pw.text !== "" || busy || error !== "" || warning !== ""
    readonly property bool awake: asking || rest.running
    property real turn: 0
    property date now: new Date()

    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function wake() { rest.restart(); }
    function focusField() { pw.forceActiveFocus(); }
    function wrong() { fall.restart(); }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Timer { interval: 100; running: root.visible && root.lively; repeat: true; onTriggered: root.turn += 0.07 }
    Timer { id: rest; interval: 6000; running: true; onTriggered: if (!root.busy) root.error = "" }

    component Mono: Text {
        font.family: root.mono
        font.pixelSize: 15 * root.unit
        color: root.ink
        textFormat: Text.PlainText
        style: Text.Outline
        styleColor: root.fade(root.bg, 0.55)
    }
    component Pixel: Mono { font.family: root.pixel; color: root.accent }
    component Shade: Rectangle {
        property real a: 0.8
        property bool flip: false
        gradient: Gradient {
            GradientStop { position: 0; color: root.fade(root.bg, flip ? 0 : a) }
            GradientStop { position: 0.5; color: root.fade(root.bg, a * 0.36) }
            GradientStop { position: 1; color: root.fade(root.bg, flip ? a : 0) }
        }
    }

    Rectangle { anchors.fill: parent; color: root.bg }
    Image {
        id: pic
        anchors.fill: parent
        source: root.picture
        sourceSize: Qt.size(root.width, 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        scale: root.asking ? 1.03 : 1
        Behavior on opacity { NumberAnimation { duration: 500 } }
        Behavior on scale { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }
    Shade { width: parent.width; height: 230 * root.unit; a: 0.55 }
    Shade { anchors.bottom: parent.bottom; width: parent.width; height: 460 * root.unit; flip: true; a: 0.9 }
    Rectangle {
        anchors.fill: parent
        color: root.bg
        opacity: root.asking ? 0.3 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    ShaderEffect {
        anchors.fill: parent
        property real amount: 0.2
        property real sweep: 1
        property real radius: 0
        property vector2d size: Qt.vector2d(width, height)
        property color tint: root.accent
        fragmentShader: "tube.frag.qsb"
        NumberAnimation on sweep { from: 0; to: 1; duration: 1100 }
    }

    // Drifting dust
    Repeater {
        model: 26
        Text {
            required property int index
            readonly property real seed: (Math.sin(index * 91.7) * 43758.5) % 1
            readonly property real s: Math.abs(seed)
            x: root.width * Math.abs((Math.sin(index * 12.9) * 9301.3) % 1) + Math.sin(root.turn * 0.12 + index) * 16
            y: root.height * (0.06 + 0.62 * s) - Math.cos(root.turn * 0.1 + index * 2) * 12
            text: ["·", "+", "·", "*", "·", "˙"][index % 6]
            font.family: root.mono
            font.pixelSize: (12 + 8 * s) * root.unit
            color: index % 3 ? root.accent : root.ink
            opacity: 0.12 + 0.5 * Math.max(0, Math.sin(root.turn * (0.35 + s * 0.5) + index * 1.7))
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        cursorShape: root.awake ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: m => {
            if (last.x >= 0 && Math.abs(m.x - last.x) + Math.abs(m.y - last.y) > 2) root.wake();
            last = Qt.point(m.x, m.y);
        }
        onPressed: { root.wake(); root.focusField(); }
    }

    // Top left: who and what
    Column {
        x: 48 * root.unit; y: 40 * root.unit
        spacing: 7 * root.unit
        Pixel { text: "┌─ " + root.who; font.pixelSize: 18 * root.unit }
        Pixel {
            text: "└─ " + root.status + (Math.floor(root.now.getTime() / 1000) % 2 ? " █" : "  ")
            color: root.ink
            font.pixelSize: 15 * root.unit
        }
    }

    // Under it: the weather, smaller than on the empty workspace
    Row {
        visible: root.weather !== null
        x: 48 * root.unit; y: 112 * root.unit
        spacing: 16 * root.unit
        Sky {
            kind: root.weather?.kind ?? "clear"
            day: root.weather?.day ?? true
            south: root.weather?.south ?? false
            lively: root.lively
            px: 8.5 * root.unit
            mono: root.mono
            bg: root.bg; ink: root.ink; accent: root.accent; accent2: root.accent2; spark: root.accent2
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6 * root.unit
            Pixel { text: Math.round(root.weather?.temp ?? 0) + "°"; font.pixelSize: 34 * root.unit }
            Pixel { text: root.weather?.label ?? ""; color: root.ink; font.pixelSize: 15 * root.unit }
            Mono {
                text: Math.round(root.weather?.low ?? 0) + "° to " + Math.round(root.weather?.high ?? 0) + "°"
                font.pixelSize: 13 * root.unit
            }
            Mono { visible: text !== ""; text: root.weather?.rain ?? ""; color: root.accent2; font.pixelSize: 13 * root.unit }
        }
    }

    // Top right: the ringed planet
    Item {
        id: planet
        anchors { right: parent.right; top: parent.top; rightMargin: 52 * root.unit; topMargin: 30 * root.unit }
        width: globe.implicitWidth; height: globe.implicitHeight
        readonly property string art: {
            const W = 43, H = 19, ramp = " .:-=+*#%@", turn = root.turn * 0.6;
            let out = "";
            for (let y = 0; y < H; y++) {
                for (let x = 0; x < W; x++) {
                    const u = (x - W / 2 + 0.5) / 12, v = (y - H / 2 + 0.5) / 6.6, r2 = u * u + v * v;
                    const tilt = v + u * 0.32, ring = Math.sqrt(u * u + tilt * tilt * 14);
                    const onRing = ring > 1.36 && ring < 1.72;
                    if (r2 < 1 && !(onRing && tilt > 0)) {
                        const z = Math.sqrt(1 - r2), lon = Math.atan2(u, z) + turn;
                        const land = Math.sin(lon * 3 + Math.sin(v * 5) * 1.3) + Math.cos(v * 7 + lon) * 0.6;
                        const light = Math.max(0, -u * 0.55 - v * 0.45 + z * 0.7);
                        out += ramp[Math.max(1, Math.min(9, Math.floor(light * 7 + land * 1.4 + 1.6)))];
                    } else out += onRing ? (Math.sin(Math.atan2(tilt, u) * 9 + turn * 3) > -0.4 ? "·" : "=") : " ";
                }
                if (y < H - 1) out += "\n";
            }
            return out;
        }
        Canvas {
            id: halo
            anchors.centerIn: parent
            width: globe.implicitWidth * 1.5; height: globe.implicitHeight * 1.7
            property color c: root.bg
            onCChanged: requestPaint()
            onPaint: {
                const g = getContext("2d");
                g.reset();
                g.scale(1, height / width);
                const r = width / 2, f = g.createRadialGradient(r, r, 0, r, r, r);
                f.addColorStop(0, root.fade(c, 0.62)); f.addColorStop(0.55, root.fade(c, 0.4)); f.addColorStop(1, root.fade(c, 0));
                g.fillStyle = f;
                g.fillRect(0, 0, width, width);
            }
        }
        Mono {
            id: globe
            text: planet.art
            color: Qt.lighter(root.accent, 1.12)
            font.bold: true
            font.pixelSize: 12.5 * root.unit
            lineHeight: 0.92
            styleColor: root.fade(root.bg, 0.8)
        }
    }

    // Bottom left: the clock
    Column {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 52 * root.unit; bottomMargin: 48 * root.unit }
        spacing: 26 * root.unit
        Row {
            id: clock
            readonly property string value: Qt.formatTime(root.now, "HH:mm")
            readonly property var map: ({
                "0": "111101101101111",
                "1": "010110010010111",
                "2": "111001111100111",
                "3": "111001111001111",
                "4": "101101111001001",
                "5": "111100111001111",
                "6": "111100111101111",
                "7": "111001001001001",
                "8": "111101111101111",
                "9": "111101111001111"
            })
            readonly property real cell: 27 * root.unit
            spacing: cell
            Repeater {
                model: 5
                Grid {
                    required property int index
                    readonly property string ch: clock.value[index] ?? "0"
                    readonly property bool colon: index === 2
                    columns: colon ? 1 : 3
                    spacing: clock.cell * 0.14
                    Repeater {
                        model: parent.colon ? 5 : 15
                        Item {
                            required property int index
                            readonly property bool on: parent.colon ? index % 2 === 1 : clock.map[parent.ch]?.[index] === "1"
                            width: clock.cell; height: clock.cell
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 1.75
                                height: width
                                radius: width * 0.3
                                color: root.accent
                                opacity: parent.on ? 0.06 : 0
                                Behavior on opacity { NumberAnimation { duration: 400 } }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 1.3
                                height: width
                                radius: width * 0.25
                                color: root.accent
                                opacity: parent.on ? 0.14 : 0
                                Behavior on opacity { NumberAnimation { duration: 400 } }
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: width * 0.16
                                color: root.accent
                                opacity: parent.on ? 1 : 0.05
                                scale: parent.on ? 1 : 0.6
                                Behavior on opacity { NumberAnimation { duration: 400 } }
                                Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                            }
                        }
                    }
                }
            }
        }
        Pixel { text: Qt.locale("en_US").toString(root.now, "dddd, d MMMM"); color: root.ink; font.pixelSize: 22 * root.unit }
    }

    // Bottom right: calendar and small gauges
    Column {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 52 * root.unit; bottomMargin: 48 * root.unit }
        spacing: 20 * root.unit
        Column {
            anchors.right: parent.right
            spacing: 6 * root.unit
            Pixel {
                text: "── " + Qt.locale("en_US").toString(root.now, "MMMM") + " ──"
                width: days.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 15 * root.unit
            }
            Grid {
                id: days
                columns: 7
                readonly property int first: new Date(root.now.getFullYear(), root.now.getMonth(), 1).getDay()
                readonly property int total: new Date(root.now.getFullYear(), root.now.getMonth() + 1, 0).getDate()
                readonly property int today: root.now.getDate()
                Repeater {
                    model: 7 + Math.ceil((days.first + days.total) / 7) * 7
                    Rectangle {
                        required property int index
                        readonly property int d: index - 7 - days.first + 1
                        readonly property bool now: d === days.today
                        width: 46 * root.unit; height: 25 * root.unit
                        radius: 5 * root.unit
                        color: now ? root.accent : "transparent"
                        Mono {
                            anchors.centerIn: parent
                            text: parent.index < 7 ? "SMTWTFS"[parent.index] : parent.d > 0 && parent.d <= days.total ? parent.d : ""
                            color: parent.now ? root.bg : parent.index < 7 ? root.accent2 : root.ink
                            styleColor: parent.now ? "transparent" : root.fade(root.bg, 0.55)
                            opacity: parent.index >= 7 && parent.d < days.today ? 0.55 : 1
                            font.pixelSize: 14 * root.unit
                            font.bold: parent.now
                        }
                    }
                }
            }
        }
        Column {
            anchors.right: parent.right
            spacing: 5 * root.unit
            Repeater {
                model: root.gauges.concat([root.moon])
                Row {
                    id: line
                    required property var modelData
                    readonly property int n: Math.round((modelData.value ?? 0) * 12)
                    spacing: 12 * root.unit
                    Mono { text: line.modelData.name; width: 72 * root.unit; color: root.ink; font.pixelSize: 14 * root.unit }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2 * root.unit
                        Repeater {
                            model: 12
                            Rectangle {
                                required property int index
                                width: 7 * root.unit
                                height: 11 * root.unit
                                radius: 1
                                color: index < line.n ? (line.modelData.tone ?? root.accent) : root.fade(root.ink, 0.22)
                            }
                        }
                    }
                    Mono {
                        text: line.modelData.text
                        width: 118 * root.unit
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 14 * root.unit
                    }
                }
            }
            Mono {
                visible: root.playing !== ""
                text: "♪ " + root.playing
                width: 322 * root.unit
                elide: Text.ElideRight
                color: root.accent2
                font.pixelSize: 14 * root.unit
            }
        }
    }
    readonly property var moon: {
        const age = (((now.getTime() / 86400000 - 10962.76) % 29.530588) + 29.530588) % 29.530588,
            lit = (1 - Math.cos(age / 29.530588 * 2 * Math.PI)) / 2;
        const name = lit < 0.03 ? "new" : lit > 0.97 ? "full" : age < 14.77 ? "waxing" : "waning";
        return { name: "moon", value: lit, text: name, tone: accent2 };
    }

    // Password: one random critter per key. They say nothing about what was typed.
    ListModel { id: critters }
    function critter() {
        let s = "";
        for (let y = 0; y < 6; y++) {
            const a = Math.random() < 0.5, b = Math.random() < 0.6, c = y > 0 && y < 5 ? true : Math.random() < 0.5;
            s += (a ? "1" : "0") + (b ? "1" : "0") + (c ? "1" : "0") + (b ? "1" : "0") + (a ? "1" : "0");
        }
        return s;
    }
    function count(n) {
        while (critters.count > n) critters.remove(critters.count - 1);
        while (critters.count < n) critters.append({ art: critter() });
    }
    Item {
        id: prompt
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
        width: 860 * root.unit
        height: 120 * root.unit
        opacity: root.asking ? 1 : 0
        scale: root.asking ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Row {
            id: team
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
            readonly property real px: Math.min(8, 860 / Math.max(1, critters.count) / 7.2) * root.unit
            spacing: px * 2.6
            Repeater {
                model: critters
                Item {
                    id: bug
                    required property int index
                    required property string art
                    property real drop: 0
                    width: team.px * 5; height: team.px * 6
                    y: (root.busy ? Math.sin(root.turn * 9 + index * 0.8) * 7 * root.unit : 0) + drop
                    Component.onCompleted: { pop.start(); flash.start(); }
                    NumberAnimation {
                        id: pop
                        target: bug
                        property: "scale"
                        from: 0.1
                        to: 1
                        duration: 240
                        easing.type: Easing.OutBack
                    }
                    NumberAnimation { id: flash; target: glow; property: "opacity"; from: 0.9; to: 0; duration: 520 }
                    Rectangle {
                        anchors.centerIn: parent
                        width: team.px * 7.2; height: team.px * 8.4; radius: team.px * 1.3
                        color: root.fade(root.bg, 0.72)
                        border.width: 1
                        border.color: root.fade(root.error ? root.alert : root.accent, 0.5)
                        Rectangle { id: glow; anchors.fill: parent; radius: parent.radius; color: root.accent; opacity: 0 }
                    }
                    Grid {
                        columns: 5
                        Repeater {
                            model: 30
                            Rectangle {
                                required property int index
                                width: team.px
                                height: team.px
                                color: bug.art[index] === "1"
                                    ? (root.error ? root.alert : bug.index % 2 ? root.accent2 : root.accent)
                                    : "transparent"
                            }
                        }
                    }
                }
            }
            Rectangle {
                visible: !root.busy && root.error === ""
                width: team.px * 2.4; height: team.px * 6
                color: root.accent
                opacity: Math.floor(root.now.getTime() / 1000) % 2 ? 0.25 : 0.95
            }
        }
        Pixel {
            anchors { horizontalCenter: parent.horizontalCenter; top: team.bottom; topMargin: 26 * root.unit }
            text: root.busy
                ? "checking" + "...".slice(0, 1 + Math.floor(root.turn * 4) % 3)
                : root.error || root.warning || "enter to unlock ── esc to clear"
            color: root.error || root.warning ? Qt.lighter(root.alert, 1.25) : root.ink
            styleColor: root.fade(root.bg, 0.95)
            font.pixelSize: 15 * root.unit
        }
    }
    SequentialAnimation {
        id: fall
        NumberAnimation { target: prompt; property: "anchors.horizontalCenterOffset"; to: 18; duration: 50 }
        NumberAnimation { target: prompt; property: "anchors.horizontalCenterOffset"; to: -18; duration: 90 }
        NumberAnimation { target: prompt; property: "anchors.horizontalCenterOffset"; to: 9; duration: 70 }
        NumberAnimation { target: prompt; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
        PauseAnimation { duration: 700 }
        ScriptAction { script: if (!root.busy) root.count(pw.text.length) }
    }
    Pixel {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 52 * root.unit }
        text: "▸ type to unlock"
        font.pixelSize: 15 * root.unit
        opacity: !root.asking && !root.awake ? 0.35 + 0.35 * Math.sin(root.turn * 1.4) : 0
        visible: opacity > 0
    }
    TextInput {
        id: pw
        width: 1; height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        onTextEdited: { root.error = ""; root.wake(); }
        onTextChanged: if (!root.busy && !(text === "" && fall.running)) root.count(text.length)
        onAccepted: {
            if (text === "" || root.busy) return;
            const t = text;
            root.busy = true;
            text = "";
            root.submit(t);
        }
        Keys.onEscapePressed: { text = ""; root.error = ""; }
        Keys.onUpPressed: { root.wake(); root.arrow(-1); }
        Keys.onDownPressed: { root.wake(); root.arrow(1); }
    }
    onBusyChanged: if (!busy && !fall.running) count(pw.text.length)

    Item {
        id: tools
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 * root.unit }
        width: childrenRect.width; height: childrenRect.height
        opacity: root.awake ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
    }

    Curtain {
        id: tube
        anchors.fill: parent
        gap: root.moves ? 0 : 1
        bg: root.bg
        tone: root.accent
        mono: root.mono
        px: 12 * root.unit
        NumberAnimation on gap { id: lit; running: root.moves; from: 0; to: 1; duration: 460; easing.type: Easing.OutCubic }
        NumberAnimation on gap { id: shut; running: false; to: 0; duration: 220; easing.type: Easing.InCubic }
    }
}
