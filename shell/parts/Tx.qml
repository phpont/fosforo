import QtQuick
import qs.core

Text {
    property int px: Look.size
    color: Look.text
    font.family: Look.font
    font.pixelSize: px
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
}
