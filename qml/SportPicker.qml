import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Row {
    id: picker
    property string sport
    signal picked(string choice)
    width: parent.width
    spacing: Theme.paddingSmall
    Repeater {
        model: ["Run","Walk","Ride","Hike"]
        Rectangle {
            property bool selected: modelData === picker.sport
            width: (picker.width-3*picker.spacing)/4
            height: Math.max(Theme.itemSizeMedium, content.height+Theme.paddingMedium*2)
            radius: Theme.paddingMedium
            color: selected ? Chart.colors.tint : Chart.colors.card
            border.width: selected ? 2 : 0
            border.color: Chart.colors.good
            Column {
                id: content
                anchors.centerIn: parent
                spacing: Theme.paddingSmall
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; symbol: modelData; width: Theme.fontSizeLarge; ink: selected ? Chart.colors.good : Chart.colors.ink2 }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData
                    color: selected ? Chart.colors.good : Chart.colors.ink2
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: selected
                }
            }
            MouseArea { anchors.fill: parent; onClicked: picker.picked(modelData) }
        }
    }
}
