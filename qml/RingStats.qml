import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Row {
    id: stats
    property var day
    width: parent.width
    Repeater {
        model: ["Steps", "Active kcal", "Sleep score"]
        Metric {
            property var number: stats.day ? stats.day[["steps", "active_kcal", "sleep"][index]] : undefined
            width: stats.width / 3
            label: modelData
            labelAbove: false
            valueSize: Theme.fontSizeLarge
            value: typeof number === "number" ? Math.round(number) : "—"
            valueColor: [Chart.colors.good,Chart.colors.wake,Chart.colors.light][index]
            labelColor: Chart.colors.muted
        }
    }
}
