import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F
Column {
    id: stats
    property var workout
    readonly property bool weekly: workout.count !== undefined
    spacing: Theme.paddingLarge
    Metric {
        width: parent.width
        value: (stats.workout.meters/1000).toFixed(2)
        size: Theme.fontSizeHuge * 1.7
        caption: "KILOMETRES"
    }
    Row {
        width: parent.width
        Metric { width: parent.width/2; value: F.duration(stats.workout.ms); caption: "ACTIVE TIME" }
        Metric {
            width: parent.width/2
            value: stats.weekly ? stats.workout.count : F.speed(stats.workout)
            caption: stats.weekly ? "WORKOUTS" : stats.workout.sport === "Ride" ? "AVG KM/H" : "AVG MIN/KM"
        }
    }
}
