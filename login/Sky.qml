import QtQuick

// The weather right now, shaded in characters like the planet. One layer per colour. Plain QtQuick, the login uses it too.
Item {
    id: root
    property string kind: "clear"
    property bool day: true
    property real px: 12
    property bool lively: true
    property bool south: false
    property string mono: "monospace"
    property color bg: "#190a03"
    property color ink: "#f7dfd5"
    property color accent: "#fd9566"
    property color accent2: "#e6c27a"
    property color spark: "#f2c14e"
    property real turn: 0
    readonly property int w: 42
    readonly property int h: 17
    readonly property string ramp: " .:-=+*#%@"
    readonly property bool clouded: kind === "partly" || kind === "cloudy" || wet
    readonly property bool wet: kind === "rain" || kind === "storm" || kind === "snow"
    readonly property bool flash: kind === "storm" && Math.sin(turn * 1.3) + Math.sin(turn * 3.1) > 1.05
    readonly property real phase: ((Date.now() / 86400000 - 10962.76) % 29.530588 + 29.530588) % 29.530588 / 29.530588 * 2 * Math.PI
    implicitWidth: cloud.implicitWidth
    implicitHeight: cloud.implicitHeight
    Timer { interval: 100; repeat: true; running: root.visible && root.lively; onTriggered: root.turn += 0.07 }

    function paint(f) {
        let s = "";
        for (let y = 0; y < h; y++) {
            for (let x = 0; x < w; x++) s += f(x, y);
            if (y < h - 1) s += "\n";
        }
        return s;
    }
    function shade(v) { return ramp[Math.max(1, Math.min(9, Math.floor(v)))]; }
    function noise(a, b) { return Math.abs(Math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1; }

    // Cloud: lit balls, flat at the bottom. [x, y, radius], in rows; a character is about half as wide as tall.
    readonly property var puffs: {
        const low = kind === "partly" ? 2.5 : 0;
        return [
            [9, 6.8 + low, 3],
            [15.5, 4.8 + low, 4.1],
            [23, 5 + low, 4.6],
            [30, 6.6 + low, 3.5],
            [35, 7.8 + low, 2.2],
            [20, 7.8 + low, 3.4],
            [5.5, 8 + low, 1.9]
        ];
    }
    readonly property real base: kind === "partly" ? 11.6 : 9.1
    function cloudAt(x, y) {
        if (y > base) return " ";
        let top = -1, light = 0;
        for (let i = 0; i < puffs.length; i++) {
            const p = puffs[i], r = p[2] * (1 + 0.04 * Math.sin(turn * 0.8 + i * 1.7));
            const u = (x - p[0] - Math.sin(turn * 0.22 + i * 0.4) * 0.8) / 1.9 / r, v = (y - p[1]) / r, d = u * u + v * v;
            if (d >= 1) continue;
            const z = Math.sqrt(1 - d);
            if (z * r > top) { top = z * r; light = -u * 0.45 - v * 0.75 + z * 0.55; }
        }
        if (top < 0) return " ";
        const wisp = Math.sin(x * 0.55 + turn * 0.6 + Math.sin(y * 1.1) * 1.4) * 0.5 + Math.sin(y * 1.7 - x * 0.23 + turn * 0.35) * 0.4;
        return shade(light * 6.6 + wisp + (flash ? 4 : 2));
    }
    function sunAt(x, y) {
        const part = kind === "partly";
        if (part && cloudAt(x, y) !== " ") return " ";
        const R = part ? 3.9 : 4.9, u = (x - (part ? 29 : 20.5)) / 1.9 / R, v = (y - (part ? 4.6 : 8)) / R, d = Math.sqrt(u * u + v * v);
        if (d < 1) {
            const z = Math.sqrt(1 - d * d), lon = Math.atan2(u, z) + turn * 0.6;
            const boil = Math.sin(lon * 4 + Math.sin(v * 6 + turn * 0.3) * 1.6) + Math.cos(v * 8 - lon * 2) * 0.7;
            return shade(z * 5.5 + boil * 1.3 + 2.6);
        }
        const a = Math.atan2(v, u), flare = 1.34 + 0.2 * Math.sin(a * 8 + turn * 0.5) + 0.14 * Math.sin(a * 5 - turn * 0.9);
        return d < 1.13 ? " " : d < flare ? "+" : d < flare + 0.14 ? ":" : d < flare + 0.3 ? "·" : " ";
    }
    function moonAt(x, y) {
        const part = kind === "partly";
        if (part && cloudAt(x, y) !== " ") return " ";
        const R = part ? 4.1 : 6.2, u = (x - (part ? 29 : 20.5)) / 1.9 / R, v = (y - (part ? 4.6 : 8)) / R, d = u * u + v * v;
        if (d < 1) {
            const z = Math.sqrt(1 - d), lon = Math.atan2(u, z) + turn * 0.12, lat = Math.asin(v);
            // South of the equator the lit side is mirrored.
            const side = south ? -1 : 1;
            const sun = side * u * Math.sin(phase) - z * Math.cos(phase);
            let pit = 0;
            for (const c of [[0.3, -0.4, 0.34], [1.5, 0.3, 0.42], [2.8, -0.2, 0.36], [3.9, 0.5, 0.3], [5.1, -0.5, 0.4], [5.8, 0.25, 0.28]]) {
                let e = (lon - c[0]) % (2 * Math.PI);
                if (e < -Math.PI) e += 2 * Math.PI; else if (e > Math.PI) e -= 2 * Math.PI;
                const q = Math.sqrt(e * e + (lat - c[1]) * (lat - c[1])) / c[2];
                pit += q < 0.8 ? -2.2 : q < 1.1 ? 1.3 : 0;
            }
            return sun <= 0.02 ? (noise(x, y) > 0.7 ? "." : " ") : shade(3 + sun * 5.5 + pit);
        }
        return d > 1.5 && noise(x, y) > 0.965 ? (Math.sin(turn * 1.4 + x * 3 + y) > 0.1 ? "+" : "·") : " ";
    }
    function fallAt(x, y) {
        if (y < 10 || x < 4 || x > 37) return " ";
        if (kind === "snow") {
            const sway = Math.round(Math.sin(turn * 0.9 + y * 0.8) * 1.2);
            return noise(x + sway, y - Math.floor(turn * 3)) > 0.88 ? "*·+"[(x + y) % 3] : " ";
        }
        if (y === h - 1) return noise(x, Math.floor(turn * 5)) > 0.8 ? "_" : noise(x, Math.floor(turn * 5)) > 0.72 ? "." : " ";
        const n = noise(x + y, y - Math.floor(turn * 10));
        return n > 0.86 ? "/" : n > 0.8 ? "," : " ";
    }
    function fogAt(x, y) {
        const d = Math.sin(x * 0.17 + turn * (y % 2 ? 0.5 : -0.35) + y * 1.3) + Math.sin(x * 0.07 - turn * 0.2 + y * 0.6) * 0.8;
        const edge = Math.min(1, Math.min(x, w - 1 - x) / 8) * Math.min(1, Math.min(y, h - 1 - y) / 4);
        const v = (d + 1) * 3.2 * edge;
        return v < 1 ? " " : shade(v);
    }
    readonly property var bolt: ["     /", "    / ", "   /__", "     /", "    / ", "   /  ", "  '   "]

    component Layer: Text {
        font.family: root.mono
        font.pixelSize: root.px
        font.bold: true
        lineHeight: 0.92
        textFormat: Text.PlainText
        style: Text.Outline
        styleColor: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, 0.7)
    }
    Layer {
        visible: root.kind === "clear" || root.kind === "partly"
        color: Qt.lighter(root.accent, 1.12)
        text: visible ? root.paint(root.day ? root.sunAt : root.moonAt) : ""
    }
    Layer {
        id: cloud
        color: root.kind === "partly" ? root.ink : root.flash ? root.ink : Qt.lighter(root.accent, 1.12)
        text: root.paint(root.kind === "fog" ? root.fogAt : root.clouded ? root.cloudAt : () => " ")
    }
    Layer {
        visible: root.wet
        color: root.accent2
        text: visible ? root.paint(root.fallAt) : ""
    }
    Layer {
        visible: root.flash
        color: root.spark
        text: visible ? root.paint((x, y) => root.bolt[y - 9]?.[x - 18] ?? " ") : ""
    }
}
