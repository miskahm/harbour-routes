import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Page {
    backgroundColor: Chart.colors.bg
    objectName: "sounds"
    PageTitleBar {
        id: bar
        x: Theme.horizontalPageMargin
        width: parent.width-2*x
        detail: "Workouts"
        title: "Sounds"
    }
    SilicaFlickable {
        anchors { top: bar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: settings.height
        Column {
            id: settings
            width: parent.width
            spacing: Theme.paddingLarge
            TextSwitch {
                text: "Workout sounds"
                description: "Play cues for countdown, start, pause and save."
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
        }
    }
}
