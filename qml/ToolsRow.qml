import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Rectangle {
    id: tools
    property string sport
    color: Chart.colors.card
    height: Theme.itemSizeLarge + Theme.paddingSmall
    Rectangle { width: parent.width; height: 1; color: Chart.colors.rule }
    Row {
        anchors.fill: parent
        Repeater {
            model: ["Progress","Maps","Oura","Sounds"]
            BackgroundItem {
                width: tools.width/4
                height: tools.height
                onClicked: {
                    var path = ["Progress.qml","Maps.qml","SyncPage.qml","Sounds.qml"][index]
                    pageStack.push(Qt.resolvedUrl(path), index === 0 ? {sport:tools.sport} : {})
                }
                Column {
                    spacing: Theme.paddingSmall
                    anchors.centerIn: parent
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; symbol: modelData; width: Theme.fontSizeLarge }
                    Label { text: modelData; font.pixelSize: Theme.fontSizeExtraSmall; color: Chart.colors.ink }
                }
            }
        }
    }
}
