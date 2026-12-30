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
    property var days: exchange.read().rows || []
    property string ring: {
        for (var i=0; i<days.length; i++) {
            var day = days[i]
            if (day.date !== workout.date) continue
            return "Oura   ·   " + (day.steps === undefined ? "—" : Math.round(day.steps)) + " daily steps   ·   Sleep "
                    + (day.sleep === undefined ? "—" : Math.round(day.sleep))
        }
        return ""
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
        detail: page.workout.date + "   " + page.workout.time
    }
    Flickable {
        anchors { top: headerBar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge
            Item { width: 1; height: 1 }
            Stats { x: Theme.horizontalPageMargin; width: parent.width-2*x; workout: page.workout }
            SectionTitle { x: Theme.horizontalPageMargin; width: parent.width-2*x; text: "Route" }
            Trace {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                height: width*0.8
                points: page.points
                onExpand: pageStack.push(Qt.resolvedUrl("MapPage.qml"), {workoutId:page.workout.id})
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                visible: text.length>0
                color: Chart.colors.good
                text: page.ring
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
            }
            SectionTitle { x: Theme.horizontalPageMargin; width: parent.width-2*x; text: "Kilometre splits"; visible: page.splits.length>0 }
            Repeater {
                model: page.splits
                delegate: Row {
                    x: Theme.horizontalPageMargin
                    width: parent.width-2*x
                    Label { width: parent.width/2; color: Chart.colors.muted; text: (index+1) + " km" }
                    Label {
                        width: parent.width/2
                        horizontalAlignment: Text.AlignRight
                        color: Chart.colors.ink
                        text: modelData
                    }
                }
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                enabled: page.points.length>0
                text: "Export GPS to GPX"
                onClicked: result.text = tracker.exportGpx(page.workout.id)
            }
            Label {
                id: result
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "GPX includes locations and times in Documents/Routes."
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Chart.colors.muted
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Delete workout"
                onClicked: pageStack.push(Qt.resolvedUrl("Confirm.qml"), {workoutId:page.workout.id})
            }
        }
    }
}
