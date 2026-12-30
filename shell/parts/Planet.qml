import QtQuick
import qs.core

// A small ringed planet, drawn in characters. Only runs while visible.
Glow {
    id: root
    property real turn: 0
    font.family: Look.font
    px: 10
    lineHeight: 0.92
    Timer { interval: 90; repeat: true; running: root.visible && Look.lively; triggeredOnStart: true; onTriggered: root.turn += 0.07 }
    text: {
        const W = 27, H = 13, ramp = " .:-=+*#%@";
        let out = "";
        for (let y = 0; y < H; y++) {
            for (let x = 0; x < W; x++) {
                const u = (x - W / 2 + 0.5) / 7.6, v = (y - H / 2 + 0.5) / 4.3, r2 = u * u + v * v;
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
}
