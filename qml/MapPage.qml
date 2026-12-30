import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F

Page {
    id: page
    property int workoutId
    property bool live: false
    property var track: tracker.points(workoutId)
    backgroundColor: "#0a1d28"
    backNavigation: false
    Timer {
        interval: 3000
        repeat: true
        running: page.live && tracker.running && Qt.application.state === Qt.ApplicationActive
        onTriggered: page.track = tracker.points(page.workoutId)
    }
    Row {
        id: top
        width: parent.width
        IconButton {
            icon.source: "image://theme/icon-m-back"
            onClicked: pageStack.pop()
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: page.live ? (tracker.live.meters/1000).toFixed(2)+" km   ·   "+F.duration(tracker.live.ms) : "Saved route"
            color: "#ecf6f5"
        }
    }
    Trace {
        id: map
        anchors { top: top.bottom; bottom: controls.top; left: parent.left; right: parent.right }
        points: page.track
        interactive: true
        follow: page.live
        region: page.live ? tracker.region : ({})
    }
    Column {
        id: controls
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: Theme.paddingMedium
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.paddingMedium
            Button { width: page.width*0.2; text: "−"; onClicked: map.zoom(-1) }
            Button { width: page.width*0.4; text: page.live ? "Follow" : "Fit route"; onClicked: map.reset() }
            Button { width: page.width*0.2; text: "+"; onClicked: map.zoom(1) }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "openstreetmap.org/copyright"
            color: "#9bc0c6"
            font.pixelSize: Theme.fontSizeTiny
        }
        Item { width: 1; height: Theme.paddingSmall }
    }
}
