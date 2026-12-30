import QtQuick
import qs.core

// Title that resolves out of noise.
Glow {
    id: root
    property string value: ""
    property real shown: 1
    readonly property string noise: "░▒▓█▚▞╳┼╬#%&*"
    text: {
        const n = Math.floor(shown * value.length);
        let s = value.slice(0, n);
        for (let i = n; i < value.length; i++)
            s += value[i] === " " ? " " : noise[(i * 7 + Math.floor(shown * 40)) % noise.length];
        return s;
    }
    function play() { if (Look.motion > 0) anim.restart(); }
    onValueChanged: play()
    Component.onCompleted: play()
    NumberAnimation { id: anim; target: root; property: "shown"; from: 0; to: 1; duration: Look.ms(320); easing.type: Easing.OutQuad }
}
