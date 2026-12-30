import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Column {
    id: stats
    property var workout
    width: parent.width
    spacing: Theme.paddingMedium
    Metric {
        label: "Distance"
        labelAbove: false
        value: (stats.workout.meters/1000).toFixed(2)
        unit: "km"
        valueSize: Theme.fontSizeHuge*1.65
        valueColor: Chart.colors.good
        valueBold: true
        unitSize: Theme.fontSizeLarge
        labelColor: Chart.colors.muted
    }
    Rectangle { width: parent.width; height: 1; color: Chart.colors.rule }
    Row {
        width: parent.width
        Metric {
            width: parent.width*0.56
            label: "Active time"
            labelAbove: false
            value: F.duration(stats.workout.ms)
            valueSize: Theme.fontSizeHuge
            valueColor: Chart.colors.ink
            labelColor: Chart.colors.muted
        }
        Metric {
            width: parent.width*0.44
            label: stats.workout.sport === "Ride" ? "Avg km/h" : "Avg min/km"
            labelAbove: false
            value: F.speed(stats.workout)
            valueSize: Theme.fontSizeHuge
            valueColor: Chart.colors.ink
            labelColor: Chart.colors.muted
        }
    }
}
