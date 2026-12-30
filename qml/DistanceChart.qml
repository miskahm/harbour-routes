import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Item {
    id: chart
    property var samples
    property real maximum: {
        var m = 1
        for (var i = 0; i < samples.length; ++i) m = Math.max(m, samples[i].meters)
        return m
    }
    width: parent.width
    property real units: 7.5
    height: Theme.fontSizeTiny*units
    Rectangle {
        width: parent.width
        height: 1
        y: parent.height - Theme.fontSizeTiny*1.65
        color: Chart.colors.rule
    }
    Row {
        anchors.fill: parent
        Repeater {
            model: chart.samples
            delegate: Item {
                width: chart.width/chart.samples.length
                height: chart.height
                Rectangle {
                    id: bar
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width*0.49
                    height: Math.max(2, modelData.meters/chart.maximum*Theme.fontSizeTiny*(chart.units-3.25))
                    y: parent.height - Theme.fontSizeTiny*1.65 - height
                    radius: Math.min(height/2,Theme.paddingSmall)
                    color: !modelData.meters ? Chart.colors.rule
                          : index === chart.samples.length-1 ? Chart.colors.good : Chart.colors.chart
                }
                Label {
                    anchors.bottom: bar.top
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Theme.fontSizeTiny
                    fontSizeMode: Text.HorizontalFit
                    color: Chart.colors.ink2
                    text: modelData.meters ? (modelData.meters/1000).toFixed(1) : ""
                }
                Label {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Theme.fontSizeTiny
                    fontSizeMode: Text.HorizontalFit
                    color: index === chart.samples.length-1 ? Chart.colors.good : Chart.colors.muted
                    text: modelData.label
                }
            }
        }
    }
}
