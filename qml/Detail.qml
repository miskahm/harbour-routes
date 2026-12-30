import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F

Page {
    id: page
    backgroundColor: "#0a1d28"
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
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge
            PageHeader { title: page.workout.sport + "   " + page.workout.date }
            Stats { width: parent.width; workout: page.workout }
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
                color: "#67edcd"
                text: page.ring
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
            }
            SectionHeader { text: "Kilometre splits"; visible: page.splits.length>0 }
            Repeater {
                model: page.splits
                delegate: Label {
                    x: Theme.horizontalPageMargin
                    color: "#ecf6f5"
                    text: (index+1) + " km     " + modelData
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
                color: "#9bc0c6"
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Delete workout"
                onClicked: pageStack.push(Qt.resolvedUrl("Confirm.qml"), {workoutId:page.workout.id})
            }
        }
        VerticalScrollDecorator {}
    }
}
