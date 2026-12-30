import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Rectangle {
    id: control
    signal clicked()
    property string text
    property string symbol
    property bool primary: false
    property bool compact: false
    property color accent: Chart.colors.good
    property color foreground: primary ? Chart.colors.bg : accent
    width: parent.width
    height: compact ? Theme.itemSizeExtraSmall : Theme.itemSizeMedium
    radius: height / 2
    color: primary ? accent : Chart.colors.surface
    opacity: !enabled ? 0.4 : press.pressed ? 0.7 : 1
    Row {
        anchors.centerIn: parent
        spacing: Theme.paddingMedium
        Glyph {
            visible: control.symbol.length > 0
            symbol: control.symbol
            ink: control.foreground
            width: title.font.pixelSize * 1.12
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            id: title
            width: Math.min(implicitWidth, control.width - 2*Theme.paddingLarge - (control.symbol ? font.pixelSize*1.12 + Theme.paddingMedium : 0))
            color: control.foreground
            text: control.text
            font.pixelSize: control.compact ? Theme.fontSizeSmall : Theme.fontSizeMedium
            fontSizeMode: Text.HorizontalFit
            font.bold: true
        }
    }
    MouseArea { id: press; anchors.fill: parent; onClicked: control.clicked() }
}
