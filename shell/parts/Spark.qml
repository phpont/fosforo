import QtQuick
import qs.core

// Braille graph: two samples per character.
Tx {
    property var samples: []
    property real peak: 1
    readonly property var l: [0x40, 0x44, 0x46, 0x47]
    readonly property var r: [0x80, 0xA0, 0xB0, 0xB8]
    color: Look.accent
    text: {
        let s = "";
        const m = Math.max(peak, ...samples);
        const lvl = v => Math.max(0, Math.min(3, Math.ceil(v / m * 4) - 1));
        for (let i = 0; i + 1 < samples.length; i += 2)
            s += String.fromCharCode(0x2800 + l[lvl(samples[i])] + r[lvl(samples[i + 1])]);
        return s;
    }
}
