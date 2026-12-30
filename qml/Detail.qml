import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    backgroundColor: Chart.colors.bg
    property var workout
    property var points: tracker.points(workout.id)
    property var splits: F.splits(points)
    property var times: splits.map(F.seconds)
    property real slowest: times.length ? Math.max.apply(null,times) : 0
    property real fastest: times.length ? Math.min.apply(null,times) : 0
    property var days: exchange.read().rows || []
    property var ring: {
        for (var i=0; i<days.length; i++)
            if (days[i].date === workout.date) return days[i]
        return null
    }
    PageTitleBar {
        id: headerBar
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            leftMargin: Theme.horizontalPageMargin
            rightMargin: Theme.horizontalPageMargin
        }
        title: page.workout.sport
        detail: F.shortDate(page.workout.date) + "   " + page.workout.time
    }
    SilicaFlickable {
        anchors { top: headerBar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge
            Item { width: 1; height: 1 }
            Stats { x: Theme.horizontalPageMargin; width: parent.width-2*x; workout: page.workout }
            SectionTitle { x: Theme.horizontalPageMargin; width: parent.width-2*x; text: "Route"; visible: page.points.length>0 }
            Trace {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                height: width*0.86
                visible: page.points.length>0
                points: page.points
                onExpand: pageStack.push(Qt.resolvedUrl("MapPage.qml"), {workoutId:page.workout.id})
            }
            Label {
                visible: !page.points.length
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "No GPS points recorded for this workout."
                color: Chart.colors.muted
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
            }
            Card {
                visible: !!page.ring
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                SectionTitle { text: "Oura  ·  Daily summary" }
                RingStats { day: page.ring }
            }
            SectionTitle { x: Theme.horizontalPageMargin; width: parent.width-2*x; text: "Kilometre splits"; visible: page.splits.length>0 }
            Repeater {
                model: page.splits
                delegate: Row {
                    x: Theme.horizontalPageMargin
                    width: parent.width-2*x
                    Label {
                        width: parent.width*0.23
                        color: Chart.colors.ink2
                        text: (index+1) + " km"
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.paddingMedium
                        radius: height/2
                        width: parent.width*0.53
                        color: Chart.colors.surface
                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: parent.width * (page.slowest ? F.seconds(modelData)/page.slowest : 0)
                            color: F.seconds(modelData) === page.fastest ? Chart.colors.good : Chart.colors.chart
                        }
                    }
                    Label {
                        width: parent.width*0.24
                        horizontalAlignment: Text.AlignRight
                        color: Chart.colors.ink
                        font.pixelSize: Theme.fontSizeSmall
                        text: modelData
                    }
                }
            }
            Row {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                spacing: Theme.paddingSmall
                RouteButton {
                    width: (parent.width-parent.spacing)*0.57
                    compact: true
                    visible: page.points.length>0
                    symbol: "share"
                    text: "Export GPX"
                    onClicked: result.text = tracker.exportGpx(page.workout.id)
                }
                RouteButton {
                    width: (parent.width-parent.spacing)*0.43
                    compact: true
                    text: "Delete"
                    accent: Chart.colors.bad
                    onClicked: pageStack.push(Qt.resolvedUrl("Confirm.qml"), {workoutId:page.workout.id})
                }
            }
            Label {
                id: result
                visible: page.points.length>0
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "GPX includes locations and times in Documents/Routes."
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Chart.colors.muted
            }
        }
    }
}
