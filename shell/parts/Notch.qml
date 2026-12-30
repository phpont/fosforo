import QtQuick

// Turns wheel events into whole steps. A touchpad sends dozens of tiny ones per swipe.
QtObject {
    id: root
    property real sum: 0
    signal step(int d)
    function feed(w) {
        const a = w.angleDelta.y;
        if (a * sum < 0) sum = 0;
        sum += a;
        const n = Math.trunc(sum / 120);
        sum -= n * 120;
        for (let i = 0; i < Math.abs(n); i++) step(n > 0 ? 1 : -1);
    }
}
