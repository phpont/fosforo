import QtQuick
import QtQuick.Effects
import qs.core

// Text with a phosphor halo. Only for titles, focus and big numbers.
Text {
    id: root
    property int px: Look.size
    property real strength: 1
    color: Look.accent
    font.family: Look.titleFont
    font.pixelSize: px
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    layer.enabled: Look.glow > 0 && visible
    layer.effect: MultiEffect {
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: root.color
        shadowBlur: 1
        blurMax: Math.max(8, root.px)
        shadowOpacity: Math.min(1, Look.glow * 1.5 * root.strength)
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 0
    }
}
