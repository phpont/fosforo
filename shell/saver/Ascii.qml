import QtQuick

// Draws a world made of characters. The heavy shader runs with six samples per character, not per pixel.
Item {
    id: root
    // city, cosmos or journey
    property string world: "city"
    property real time: 0
    property real seed: 1
    property real wet: 0
    property string mono: "monospace"
    property real px: 13
    property real glow: 0.5
    property real scan: 0.4
    property url picture: ""
    property color bg: "#190a03"
    // line, dim, accent, accent2, accent3, text, alert, warn
    property var tones: ["#5b495b", "#af99b0", "#e1a0e4", "#eca1bb", "#b6b3ed", "#eedfee", "#f66d67", "#f7b65d"]
    readonly property string chars: " .:-=+*#%@,'`_~|/\\()<>LJ7TYVXoxzivnu\"^;!"
    readonly property int cw: Math.max(5, Math.round(metrics.advanceWidth))
    readonly property int ch: Math.max(9, Math.round(px * 1.23))
    readonly property int cols: Math.max(2, Math.ceil(width / cw))
    readonly property int rows: Math.max(2, Math.ceil(height / ch))
    clip: true
    TextMetrics { id: metrics; font.family: root.mono; font.pixelSize: root.px; text: "0" }

    Item {
        id: letters
        width: root.cw * root.chars.length
        height: root.ch
        Repeater {
            model: root.chars.length
            Text {
                required property int index
                x: index * root.cw
                width: root.cw; height: root.ch
                clip: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.chars[index]
                textFormat: Text.PlainText
                font.family: root.mono
                font.pixelSize: root.px
                font.bold: true
                color: "white"
            }
        }
    }
    ShaderEffectSource { id: sheet; sourceItem: letters; hideSource: true; visible: false; smooth: false }

    ShaderEffect {
        id: scene
        width: root.cols * 2; height: root.rows * 3
        blending: false
        property real time: root.time
        property real seed: root.seed
        property real wet: root.wet
        // Characters are not square, so this carries the shape of the screen too.
        property vector2d view: Qt.vector2d(width, height)
        property real shape: root.width / root.height
        fragmentShader: root.world + ".frag.qsb"
    }
    ShaderEffectSource {
        id: samples
        sourceItem: scene
        hideSource: true
        visible: false
        smooth: false
        textureSize: Qt.size(scene.width, scene.height)
    }

    ShaderEffect {
        id: pick
        width: root.cols; height: root.rows
        blending: false
        property var world: samples
        property vector2d view: Qt.vector2d(width, height)
        property real time
        property real seed
        property real wet
        property real shape
        fragmentShader: "pick.frag.qsb"
    }
    ShaderEffectSource {
        id: grid
        sourceItem: pick
        hideSource: true
        visible: false
        smooth: false
        textureSize: Qt.size(root.cols, root.rows)
    }

    component Ink: ShaderEffect {
        blending: false
        property vector2d view: Qt.vector2d(root.width / root.cw, root.height / root.ch)
        property vector2d cell: Qt.vector2d(root.cw, root.ch)
        property real glow: root.glow
        property real scan: root.scan
        property real count: root.chars.length
        property color bg: root.bg
        property color c0: root.tones[0]
        property color c1: root.tones[1]
        property color c2: root.tones[2]
        property color c3: root.tones[3]
        property color c4: root.tones[4]
        property color c5: root.tones[5]
        property color c6: root.tones[6]
        property color c7: root.tones[7]
        property var cells: grid
    }
    Ink {
        id: light
        width: root.cols; height: root.rows
        view: Qt.vector2d(root.cols, root.rows)
        fragmentShader: "halo.frag.qsb"
    }
    ShaderEffectSource {
        id: soft
        sourceItem: light
        hideSource: true
        visible: false
        smooth: true
        textureSize: Qt.size(root.cols, root.rows)
    }

    Item {
        id: room
        width: 64; height: 36
        Rectangle { anchors.fill: parent; color: root.bg }
        Image {
            anchors.fill: parent
            source: root.picture
            sourceSize: Qt.size(64, 36)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    ShaderEffectSource { id: air; sourceItem: room; hideSource: true; visible: false; smooth: true; textureSize: Qt.size(16, 9) }

    Ink {
        anchors.fill: parent
        property var atlas: sheet
        property var halo: soft
        property var wall: air
        fragmentShader: "draw.frag.qsb"
    }
}
