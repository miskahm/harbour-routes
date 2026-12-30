import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    backgroundColor: Chart.colors.bg
    property string sport: "Run"
    property var summary: F.progress(tracker.history, sport, new Date())
    PageTitleBar {
        id: headerBar
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            leftMargin: Theme.horizontalPageMargin
            rightMargin: Theme.horizontalPageMargin
        }
        title: "Progress"
        detail: ""
    }
    Flickable {
        anchors { top: headerBar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        contentHeight: content.height + Theme.paddingLarge
        Column {
            id: content
            x: Theme.horizontalPageMargin
            width: parent.width-2*x
            spacing: Theme.paddingLarge
            Item { width: 1; height: 1 }
            SportPicker {
                sport: page.sport
                onPicked: page.sport = choice
            }
            SectionTitle { text: "All time" }
            Stats { width: parent.width; workout: page.summary }
            SectionTitle { text: "Weekly distance  ·  km" }
            Card {
                DistanceChart { samples: page.summary.weeks }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Chart.colors.muted
                    font.pixelSize: Theme.fontSizeTiny
                    text: "Weeks start on Monday. Green marks this week."
                }
            }
            SectionTitle { visible: !!page.summary.longest; text: "Personal records" }
            ValueButton {
                visible: !!page.summary.longest
                label: "Longest"
                description: page.summary.longest ? (page.summary.longest.meters/1000).toFixed(2)+" km   ·   "+page.summary.longest.date : ""
                onClicked: pageStack.push(Qt.resolvedUrl("Detail.qml"),{workout:page.summary.longest})
            }
            ValueButton {
                visible: !!page.summary.fastest
                label: "Best average (1 km or more)"
                description: page.summary.fastest ? F.speed(page.summary.fastest)+(page.sport==="Ride" ? " km/h" : " min/km")+"   ·   "+page.summary.fastest.date : ""
                onClicked: pageStack.push(Qt.resolvedUrl("Detail.qml"),{workout:page.summary.fastest})
            }
        }
    }
}
