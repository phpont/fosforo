.pragma library
// Shared by the shell, the lock and the login. boot/render.py has its own copy of the digits and the planet.
const digits = {
    "0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001",
    "5": "111100111001111", "6": "111100111101111", "7": "111001001001001", "8": "111101111101111", "9": "111101111001111",
    "-": "000000111000000", "°": "111101111000000"
};
const ramp = " .:-=+*#%@";

function noise(a, b) { return Math.abs(Math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1; }

// 0 is new, 0.5 is full.
function moon(ms) {
    const month = 29.530588, age = (ms / 86400000 - 10962.76) % month;
    return (age + month) % month / month;
}

// w and h in characters, rx and ry the radius of the globe in them.
function planet(w, h, rx, ry, turn) {
    const lines = [];
    for (let y = 0; y < h; y++) {
        let line = "";
        for (let x = 0; x < w; x++) {
            const u = (x - w / 2 + 0.5) / rx, v = (y - h / 2 + 0.5) / ry, r2 = u * u + v * v;
            const tilt = v + u * 0.32, ring = Math.sqrt(u * u + tilt * tilt * 14);
            const onRing = ring > 1.36 && ring < 1.72;
            if (r2 < 1 && !(onRing && tilt > 0)) {
                const z = Math.sqrt(1 - r2), lon = Math.atan2(u, z) + turn;
                const land = Math.sin(lon * 3 + Math.sin(v * 5) * 1.3) + Math.cos(v * 7 + lon) * 0.6;
                const light = Math.max(0, -u * 0.55 - v * 0.45 + z * 0.7);
                line += ramp[Math.max(1, Math.min(9, Math.floor(light * 7 + land * 1.4 + 1.6)))];
            } else if (onRing) line += Math.sin(Math.atan2(tilt, u) * 9 + turn * 3) > -0.4 ? "·" : "=";
            else line += " ";
        }
        lines.push(line);
    }
    return lines.join("\n");
}
