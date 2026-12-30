import QtQuick
import QtQuick.Shapes
import qs.core

// Glass box with a terminal border. The title sits inside the line, like ╭─ title ─╮.
Item {
    id: root
    property string title: ""
    property string note: ""
    property string hints: ""
    property color tone: Look.accent
    property color titleTone: tone
    property bool draw: true
    property int pad: 18
    property int inset: 7
    property real drawn: 1
    property bool glass: true
    default property alias content: body.data
    readonly property alias body: body




    function play() { if (Look.motion > 0) { drawAnim.restart(); sweepAnim.restart(); titleText.play(); } }
    Component.onCompleted: if (draw) play()

    Rectangle {
        anchors.fill: parent
        radius: Look.radius + 2
        color: root.glass ? Look.glass : Look.surface
        border.width: 1
        border.color: Look.alpha(root.tone, 0.16)
    }
    ShaderEffect {
        id: tube
        anchors.fill: parent
        visible: Look.scanlines > 0
        property real amount: Look.scanlines * 0.5
        property real sweep: 1
        property real radius: Look.radius + 2
        property vector2d size: Qt.vector2d(width, height)
        property color tint: root.tone
        fragmentShader: "../shaders/tube.frag.qsb"
        NumberAnimation on sweep { id: sweepAnim; running: false; from: 0; to: 1; duration: Look.ms(620); easing.type: Easing.OutCubic }
    }

    Shape {
        id: line
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property real x0: root.inset + 0.5
        readonly property real y0: root.inset + 0.5
        readonly property real x1: width - root.inset - 0.5
        readonly property real y1: height - root.inset - 0.5
        readonly property real r: Math.max(2, Look.radius - 3)
        readonly property real tl: x0 + r + 10
        readonly property real tr: root.title ? tl + titleText.implicitWidth + 16 : tl
        readonly property real nr: x1 - r - 10
        readonly property real nl: root.note ? nr - noteText.implicitWidth - 16 : nr
        readonly property real bl: x0 + r + 10
        readonly property real br: root.hints ? bl + hintText.implicitWidth + 16 : bl
        readonly property real len: 2 * (width + height)
        component Seg: ShapePath {
            strokeColor: Look.alpha(root.tone, 0.62)
            strokeWidth: 1.2
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            strokeStyle: root.drawn < 1 ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [line.len * root.drawn / strokeWidth + 0.01, line.len / strokeWidth]
        }
        Seg {
            startX: line.tr; startY: line.y0
            PathLine { x: line.nl; y: line.y0 }
        }
        Seg {
            startX: line.nr; startY: line.y0
            PathLine { x: line.x1 - line.r; y: line.y0 }
            PathArc { x: line.x1; y: line.y0 + line.r; radiusX: line.r; radiusY: line.r }
            PathLine { x: line.x1; y: line.y1 - line.r }
            PathArc { x: line.x1 - line.r; y: line.y1; radiusX: line.r; radiusY: line.r }
            PathLine { x: line.br; y: line.y1 }
        }
        Seg {
            startX: line.tl; startY: line.y0
            PathLine { x: line.x0 + line.r; y: line.y0 }
            PathArc { x: line.x0; y: line.y0 + line.r; radiusX: line.r; radiusY: line.r; direction: PathArc.Counterclockwise }
            PathLine { x: line.x0; y: line.y1 - line.r }
            PathArc { x: line.x0 + line.r; y: line.y1; radiusX: line.r; radiusY: line.r; direction: PathArc.Counterclockwise }
            PathLine { x: line.bl; y: line.y1 }
        }
    }
    NumberAnimation { id: drawAnim; target: root; property: "drawn"; from: 0; to: 1; duration: Look.ms(420); easing.type: Easing.OutCubic }

    Decode {
        id: titleText
        visible: root.title !== ""
        value: root.title
        px: Look.size
        color: root.titleTone
        x: line.tl + 8
        y: line.y0 - height / 2
    }
    Tx {
        id: noteText
        visible: root.note !== ""
        text: root.note
        px: Look.size - 2
        color: Look.dim
        x: line.nl + 8
        y: line.y0 - height / 2
    }
    Tx {
        id: hintText
        visible: root.hints !== ""
        text: root.hints
        px: Look.size - 3
        color: Look.dim
        x: line.bl + 8
        y: line.y1 - height / 2
    }
    Item {
        id: body
        anchors.fill: parent
        anchors.margins: root.pad
        anchors.topMargin: root.pad + (root.title ? 6 : 0)
        anchors.bottomMargin: root.pad + (root.hints ? 6 : 0)
    }
}
