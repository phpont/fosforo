import QtQuick
import QtQuick.Shapes
import qs.core

// The dark edge keeps it readable on any background.
Item {
    id: root
    property var m: null
    readonly property string kind: m?.kind ?? ""
    readonly property real w: (m?.size ?? 4) * (kind === "marker" ? 5 : 1)
    readonly property var p: m?.pts ?? []
    anchors.fill: parent
    // Flattened first, so a stroke that crosses itself does not get darker.
    layer.enabled: kind === "marker"
    opacity: kind === "marker" ? 0.42 : 1

    function n(v) { return v.toFixed(1); }
    readonly property string line: {
        if (p.length < 2) return "";
        const a = p[0], b = p[p.length - 1];
        if (kind === "box") {
            const x = Math.min(a.x, b.x), y = Math.min(a.y, b.y), r = Math.min(w * 1.5, Math.abs(b.x - a.x) / 2, Math.abs(b.y - a.y) / 2);
            const X = Math.max(a.x, b.x), Y = Math.max(a.y, b.y), arc = `A ${n(r)} ${n(r)} 0 0 1 `;
            return [
                `M ${n(x + r)} ${n(y)}`,
                `L ${n(X - r)} ${n(y)} ${arc}${n(X)} ${n(y + r)}`,
                `L ${n(X)} ${n(Y - r)} ${arc}${n(X - r)} ${n(Y)}`,
                `L ${n(x + r)} ${n(Y)} ${arc}${n(x)} ${n(Y - r)}`,
                `L ${n(x)} ${n(y + r)} ${arc}${n(x + r)} ${n(y)} Z`
            ].join(" ");
        }
        if (kind === "arrow") {
            const d = Math.hypot(b.x - a.x, b.y - a.y) || 1, h = Math.min(d, w * 5) * 0.8;
            return `M ${n(a.x)} ${n(a.y)} L ${n(b.x - (b.x - a.x) / d * h)} ${n(b.y - (b.y - a.y) / d * h)}`;
        }
        // Through the middle of each pair of points, which rounds off the hand.
        let s = `M ${n(a.x)} ${n(a.y)}`;
        for (let i = 1; i < p.length - 1; i++) {
            const c = p[i], d = p[i + 1];
            s += ` Q ${n(c.x)} ${n(c.y)} ${n((c.x + d.x) / 2)} ${n((c.y + d.y) / 2)}`;
        }
        return s + ` L ${n(b.x)} ${n(b.y)}`;
    }
    readonly property string head: {
        if (kind !== "arrow" || p.length < 2) return "";
        const a = p[0], b = p[p.length - 1], d = Math.hypot(b.x - a.x, b.y - a.y) || 1, h = Math.min(d, w * 5);
        const ux = (b.x - a.x) / d, uy = (b.y - a.y) / d, x = b.x - ux * h, y = b.y - uy * h, s = h * 0.5;
        return `M ${n(b.x)} ${n(b.y)} L ${n(x - uy * s)} ${n(y + ux * s)} L ${n(x + uy * s)} ${n(y - ux * s)} Z`;
    }
    readonly property color edge: kind === "marker" ? "transparent" : Look.alpha("#000000", 0.5)

    Shape {
        anchors.fill: parent
        visible: root.line !== ""
        preferredRendererType: Shape.CurveRenderer
        component Ink: ShapePath {
            property alias d: svg.path
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { id: svg }
        }
        Ink { d: root.line; strokeColor: root.edge; strokeWidth: root.w + 3 }
        Ink { d: root.head; strokeColor: root.edge; strokeWidth: 3 }
        Ink { d: root.line; strokeColor: root.m?.tone ?? "white"; strokeWidth: root.w }
        Ink { d: root.head; strokeColor: "transparent"; fillColor: root.m?.tone ?? "white"; strokeWidth: -1 }
    }
    Text {
        visible: root.kind === "text"
        x: root.p[0]?.x ?? 0; y: root.p[0]?.y ?? 0
        text: root.m?.text ?? ""
        textFormat: Text.PlainText
        color: root.m?.tone ?? "white"
        font.family: Look.font
        font.bold: true
        font.pixelSize: root.w * 5
        style: Text.Outline
        styleColor: "#000000"
    }
}
