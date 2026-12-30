import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F

Page {
    id: page
    backgroundColor: "#0a1d28"
    property var live: tracker.live
    property bool recording: live.id > 0
    property string sport: "Run"
    property var week: F.week(tracker.history)
    property var trace: []
    Connections {
        target: Qt.application
        onStateChanged: if (Qt.application.state === Qt.ApplicationActive) tracker.refresh()
    }
    function redraw() { trace = recording ? tracker.points(live.id) : [] }
    onRecordingChanged: redraw()
    Connections {
        target: tracker
        onStateChanged: if (!tracker.running) page.redraw()
    }
    onStatusChanged: if (status === PageStatus.Active && recording) redraw()
    Timer {
        interval: 4000
        repeat: true
        running: tracker.running && page.status === PageStatus.Active && Qt.application.state === Qt.ApplicationActive
        onTriggered: page.redraw()
        triggeredOnStart: true
    }
    SilicaListView {
        id: list
        anchors.fill: parent
        model: page.recording ? [] : tracker.history
        header: Column {
            width: page.width
            spacing: Theme.paddingLarge
            PageHeader { title: page.recording ? page.live.sport : "Routes" }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: Theme.fontSizeSmall
                color: "#67edcd"
                text: !page.recording ? "LAST 7 DAYS" : !tracker.running ? "PAUSED"
                      : page.live.accuracy ? "GPS   ± " + Math.round(page.live.accuracy) + " m" : "Waiting for GPS"
            }
            Stats { width: parent.width; workout: page.recording ? page.live : page.week }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: "#ffb562"
                visible: text.length > 0
                text: tracker.message
            }
            Row {
                visible: !page.recording
                width: parent.width-2*x
                x: Theme.horizontalPageMargin
                Repeater {
                    model: ["Run","Walk","Ride","Hike"]
                    delegate: BackgroundItem {
                        width: parent.width/4
                        height: Theme.itemSizeSmall
                        onClicked: page.sport = modelData
                        Label {
                            anchors.centerIn: parent
                            text: modelData
                            color: page.sport === modelData ? "#67edcd" : "#9bc0c6"
                        }
                        Rectangle {
                            width: parent.width*0.7
                            height: 3
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: "#67edcd"
                            visible: page.sport === modelData
                        }
                    }
                }
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: !page.recording ? "Start " + page.sport.toLowerCase() : tracker.running ? "Pause" : "Resume"
                onClicked: {
                    if (!page.recording) tracker.start(page.sport)
                    else if (tracker.running) tracker.pause()
                    else tracker.resume()
                }
            }
            Row {
                visible: page.recording && !tracker.running
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium
                Button {
                    width: page.width*0.4
                    text: "Save"
                    onClicked: {
                        var id = page.live.id
                        if (!tracker.finish(true)) return
                        var h = tracker.history
                        for (var i=0; i<h.length; i++) if (h[i].id === id) pageStack.push(Qt.resolvedUrl("Detail.qml"), {workout:h[i]})
                    }
                }
                Button {
                    width: page.width*0.4
                    text: "Discard"
                    onClicked: pageStack.push(Qt.resolvedUrl("Confirm.qml"), {discard:true})
                }
            }
            Trace {
                visible: page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                height: width*0.62
                points: page.trace
                follow: true
                region: tracker.region
                onExpand: pageStack.push(Qt.resolvedUrl("MapPage.qml"), {workoutId:page.live.id,live:true})
            }
            Row {
                visible: !page.recording
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium
                Button {
                    width: page.width*0.42
                    text: "Progress"
                    onClicked: pageStack.push(Qt.resolvedUrl("Progress.qml"), {sport:page.sport})
                }
                Button {
                    width: page.width*0.42
                    text: "Oura sync"
                    onClicked: pageStack.push(Qt.resolvedUrl("SyncPage.qml"))
                }
            }
            SectionHeader { visible: !page.recording; text: "Activity history" }
            Label {
                visible: !page.recording && !tracker.history.length
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: "#9bc0c6"
                font.pixelSize: Theme.fontSizeSmall
                text: "Choose an activity and start outdoors. Leave Routes open while recording. Pause to save."
            }
        }
        delegate: BackgroundItem {
            width: list.width
            height: Theme.itemSizeLarge
            onClicked: pageStack.push(Qt.resolvedUrl("Detail.qml"), {workout:modelData})
            Column {
                x: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                Label { color: "#ecf6f5"; text: modelData.sport + "   ·   " + F.duration(modelData.ms) }
                Label { color: "#9bc0c6"; text: modelData.date + "   " + modelData.time; font.pixelSize: Theme.fontSizeExtraSmall }
            }
            Label {
                anchors.right: parent.right
                anchors.rightMargin: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                color: "#67edcd"
                text: (modelData.meters/1000).toFixed(2) + " km"
            }
        }
        VerticalScrollDecorator {}
    }
}
