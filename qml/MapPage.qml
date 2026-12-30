import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    property int workoutId
    property bool live: false
    property var track: tracker.points(workoutId)
    backgroundColor: Chart.colors.bg
    backNavigation: false
    property bool dirty: false
    Connections {
        target: tracker
        onPointAdded: if (page.live) page.dirty = true
        onStateChanged: if (page.live && !tracker.running) page.refresh()
    }
    function refresh() {
        if (!dirty) return
        track = tracker.points(workoutId)
        dirty = false
    }
    Timer {
        interval: 3000
        repeat: true
        running: page.live && tracker.running && Qt.application.state === Qt.ApplicationActive
        triggeredOnStart: true
        onTriggered: page.refresh()
    }
    PageTitleBar {
        id: top
        x: Theme.horizontalPageMargin
        width: parent.width - 2*x
        title: page.live ? (tracker.live.meters/1000).toFixed(2)+" km   ·   "+F.duration(tracker.live.ms) : "Saved route"
        bottomPadding: Theme.paddingMedium
        NavButton {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.paddingSmall
            onClicked: pageStack.pop()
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
        Item { width: 1; height: Theme.paddingSmall }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.paddingMedium
            RouteButton { compact: true; width: page.width*0.2; text: "−"; onClicked: map.zoom(-1) }
            RouteButton { primary: true; compact: true; width: page.width*0.4; text: page.live ? "Follow" : "Fit route"; onClicked: map.reset() }
            RouteButton { compact: true; width: page.width*0.2; text: "+"; onClicked: map.zoom(1) }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "openstreetmap.org/copyright"
            color: Chart.colors.muted
            font.pixelSize: Theme.fontSizeTiny
        }
        Item { width: 1; height: Theme.paddingSmall }
    }
}
