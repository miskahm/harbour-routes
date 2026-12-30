import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    backgroundColor: Chart.colors.bg
    property var live: tracker.live
    property bool recording: live.id > 0
    readonly property bool recovered: recording && !tracker.running && tracker.message === "Recovered workout • paused"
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
    onRecordingChanged: {
        redraw()
        if (list) list.positionViewAtBeginning()
    }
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
        detail: page.recording ? "Session" : Qt.formatDate(new Date(), "ddd, d MMM")
    }
    Countdown {
        id: countdown
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
    }
    ToolsRow {
        id: tools
        sport: page.sport
        width: page.width
        anchors.bottom: parent.bottom
        visible: !page.recording && !countdown.visible
    }
    SilicaListView {
        visible: !countdown.visible
        id: list
        anchors { top: headerBar.bottom; left: parent.left; right: parent.right; bottom: tools.visible ? tools.top : parent.bottom }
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
                        text: !page.recording ? "Daily km" : !tracker.running ? (page.recovered ? "Recovered" : "Ready to save")
                              : page.live.accuracy ? "GPS ± " + Math.round(page.live.accuracy) + " m" : "Waiting for GPS"
                    }
                }
                Stats { visible: !page.recording; width: parent.width; workout: page.week }
                LiveStats { visible: page.recording; workout: page.live }
                DistanceChart {
                    visible: !page.recording && page.week.count > 0
                    units: 7
                    samples: F.daily(tracker.history, new Date())
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: Chart.colors.bad
                visible: !page.recovered && text.length > 0
                text: tracker.message
            }
            SectionTitle {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "Activity"
            }
            SportPicker {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                sport: page.sport
                onPicked: page.sportSelected(choice)
            }
            RouteButton {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                primary: true
                symbol: tracker.running ? "pause" : "play"
                accent: tracker.running ? Chart.colors.wake : Chart.colors.good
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
                RouteButton {
                    width: page.width*0.44
                    text: "Save"
                    symbol: "save"
                    onClicked: {
                        var id = page.live.id
                        if (!tracker.finish(true)) return
                        var h = tracker.history
                        for (var i=0; i<h.length; i++) if (h[i].id === id) pageStack.push(Qt.resolvedUrl("Detail.qml"), {workout:h[i]})
                    }
                }
                RouteButton {
                    width: page.width*0.44
                    text: "Discard"
                    accent: Chart.colors.bad
                    onClicked: pageStack.push(Qt.resolvedUrl("Confirm.qml"), {discard:true})
                }
            }
            Trace {
                visible: page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                height: width*(tracker.running ? 1.05 : 0.82)
                points: page.trace
                follow: tracker.running
                region: tracker.region
                onExpand: pageStack.push(Qt.resolvedUrl("MapPage.qml"), {workoutId:page.live.id,live:true})
            }
            Row {
                visible: page.recording
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium
                RouteButton {
                    width: page.width * 0.43
                    text: "Maps"
                    symbol: "Maps"
                    onClicked: pageStack.push(Qt.resolvedUrl("Maps.qml"))
                }
                RouteButton {
                    width: page.width * 0.43
                    text: "Sounds"
                    symbol: "Sounds"
                    onClicked: pageStack.push(Qt.resolvedUrl("Sounds.qml"))
                }
            }
            SectionTitle {
                visible: !page.recording
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "History" + (tracker.history.length ? "   ·   " + tracker.history.length : "")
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
            Rectangle {
                id: activity
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.horizontalPageMargin
                width: Theme.itemSizeExtraSmall
                height: width
                radius: width/2
                color: Chart.colors.card
                Glyph {
                    anchors.centerIn: parent
                    width: parent.width * 0.58
                    symbol: modelData.sport
                    ink: modelData.sport === "Walk" ? Chart.colors.wake : modelData.sport === "Ride" ? Chart.colors.light : Chart.colors.good
                }
            }
            Column {
                x: activity.x + activity.width + Theme.paddingMedium
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width*0.65 - x
                Label {
                    width: parent.width
                    color: Chart.colors.ink
                    text: modelData.sport
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                }
                Label {
                    width: parent.width
                    color: Chart.colors.muted
                    text: F.shortDate(modelData.date) + "  ·  " + modelData.time
                    font.pixelSize: Theme.fontSizeExtraSmall
                    fontSizeMode: Text.HorizontalFit
                }
            }
            Column {
                width: parent.width*0.31
                anchors.right: parent.right
                anchors.rightMargin: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    fontSizeMode: Text.HorizontalFit
                    color: Chart.colors.ink
                    text: (modelData.meters/1000).toFixed(2) + " km"
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    color: Chart.colors.muted
                    text: F.duration(modelData.ms)
                    font.pixelSize: Theme.fontSizeExtraSmall
                }
            }
        }
        VerticalScrollDecorator {}
    }
}
