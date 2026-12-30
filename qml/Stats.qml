import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F
import "Chart.js" as Chart

Row {
    id: stats
    property var workout
    readonly property bool total: workout.count !== undefined
    Metric {
        width: parent.width * 0.35
        valueBold: true
        labelColor: Chart.colors.muted
        labelAbove: false
        label: "Distance"
        value: (stats.workout.meters / 1000).toFixed(2)
        unit: "km"
        valueColor: Chart.colors.good
    }
    Metric {
        width: parent.width * 0.37
        labelColor: Chart.colors.muted
        labelAbove: false
        label: "Active time"
        value: F.duration(stats.workout.ms)
        valueColor: Chart.colors.ink
    }
    Metric {
        width: parent.width * 0.28
        labelColor: Chart.colors.muted
        labelAbove: false
        label: stats.total ? "Workouts" : stats.workout.sport === "Ride" ? "Avg km/h" : "Avg min/km"
        value: stats.total ? stats.workout.count : F.speed(stats.workout)
        valueColor: Chart.colors.ink
    }
}
