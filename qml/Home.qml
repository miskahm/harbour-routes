import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    backgroundColor: Chart.colors.bg
    property var live: tracker.live
    property bool recording: live.id > 0
    property string sport
    signal sportSelected(string choice)
    showNavigationIndicator: false
    property var week: F.week(tracker.history)
    property var trace: []
    Connections {
        target: Qt.application
        onStateChanged: if (Qt.application.state === Qt.ApplicationActive) tracker.refresh()
    }
    property bool dirty: true
    function redraw() {
        trace = recording ? tracker.points(live.id) : []
        dirty = false
    }
    onRecordingChanged: redraw()
    Connections {
        target: tracker
        onPointAdded: page.dirty = true
        onStateChanged: if (!tracker.running) page.redraw()
    }
    onStatusChanged: if (status === PageStatus.Active && recording) redraw()
    Timer {
        interval: 4000
        repeat: true
        running: tracker.running && page.status === PageStatus.Active && Qt.application.state === Qt.ApplicationActive
        onTriggered: if (page.dirty) page.redraw()
        triggeredOnStart: true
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
        title: page.recording ? page.live.sport : "Routes"
        detail: page.recording ? "Session" : ""
    }
    Countdown {
        id: countdown
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
    }
    SilicaListView {
        visible: !countdown.visible
        id: list
        anchors { top: headerBar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: page.recording ? [] : tracker.history
        header: Column {
            width: page.width
            spacing: Theme.paddingLarge
            Item { width: 1; height: 1 }
            Card {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                Row {
                    width: parent.width
                    Label {
                        width: parent.width * 0.46
                        text: page.recording ? (tracker.running ? "Recording" : "Paused") : "Last 7 days"
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true
                        color: Chart.colors.ink
                    }
                    Label {
                        width: parent.width * 0.54
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: Theme.fontSizeSmall
                        fontSizeMode: Text.HorizontalFit
                        color: page.recording && !page.live.accuracy ? Chart.colors.wake : Chart.colors.good
                        text: !page.recording ? "All activities" : !tracker.running ? "Ready to save"
                              : page.live.accuracy ? "GPS ± " + Math.round(page.live.accuracy) + " m" : "Waiting for GPS"
                    }
                }
                Stats { width: parent.width; workout: page.recording ? page.live : page.week }
                DistanceChart {
                    visible: !page.recording && page.week.count > 0
                    samples: F.daily(tracker.history, new Date())
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: Chart.colors.bad
                visible: text.length > 0
                text: tracker.message
            }
            SectionTitle {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "New workout"
            }
            SportPicker {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                sport: page.sport
                onPicked: page.sportSelected(choice)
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
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Offline maps"
                onClicked: pageStack.push(Qt.resolvedUrl("Maps.qml"))
            }
            TextSwitch {
                text: "Workout sounds"
                automaticCheck: false
                checked: tracker.sounds
                onClicked: tracker.sounds = !tracker.sounds
            }
            Column {
                visible: tracker.sounds
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                spacing: Theme.paddingMedium
                SectionTitle { text: "Distance alerts" }
                SegmentedControl {
                    property var distances: [0, 1, 5, 10]
                    model: ["Off", "1 km", "5 km", "10 km"]
                    currentIndex: distances.indexOf(tracker.milestoneKm)
                    onSelected: tracker.milestoneKm = distances[index]
                }
                Label {
                    width: parent.width
                    color: Chart.colors.muted
                    font.pixelSize: Theme.fontSizeExtraSmall
                    wrapMode: Text.Wrap
                    text: tracker.milestoneKm === 10 ? "Three chimes every 10 km."
                          : tracker.milestoneKm === 5 ? "Two chimes at 5 km, three at 10 km. Repeats every 10 km."
                          : tracker.milestoneKm === 1 ? "One chime per kilometre, two at 5 km and three at 10 km. Repeats every 10 km."
                          : "Only workout controls and the countdown make sounds."
                }
            }
            SectionTitle {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "Activity history"
            }
            Label {
                visible: !page.recording && !tracker.history.length
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: Chart.colors.muted
                font.pixelSize: Theme.fontSizeSmall
                text: "Choose an activity and start outdoors. Leave Routes open while recording. Pause to save."
            }
        }
        delegate: BackgroundItem {
            width: list.width
            height: Theme.itemSizeLarge
            onClicked: pageStack.push(Qt.resolvedUrl("Detail.qml"), {workout:modelData})
            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                anchors.bottom: parent.bottom
                height: 1
                color: Chart.colors.rule
            }
            Column {
                x: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                Label { color: Chart.colors.ink; font.pixelSize: Theme.fontSizeSmall; text: modelData.sport + "   ·   " + F.duration(modelData.ms) }
                Label { color: Chart.colors.muted; text: modelData.date + "   " + modelData.time; font.pixelSize: Theme.fontSizeExtraSmall }
            }
            Label {
                anchors.right: parent.right
                anchors.rightMargin: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                color: Chart.colors.good
                text: (modelData.meters/1000).toFixed(2) + " km"
            }
        }
        VerticalScrollDecorator {}
    }
}
