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
        detail: page.sport
    }
    SilicaFlickable {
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
                DistanceChart { units: 10; samples: page.summary.weeks }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: Chart.colors.muted
                    font.pixelSize: Theme.fontSizeTiny
                    text: "Weeks start on Monday. Green marks this week."
                }
            }
            SectionTitle { visible: !!page.summary.longest; text: "Personal records" }
            Repeater {
                model: [page.summary.longest,page.summary.fastest]
                BackgroundItem {
                    visible: !!modelData
                    width: content.width
                    height: Theme.itemSizeLarge
                    onClicked: pageStack.push(Qt.resolvedUrl("Detail.qml"), {workout:modelData})
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label {
                            color: Chart.colors.ink
                            text: index === 0 ? "Longest distance" : page.sport === "Ride" ? "Best speed" : "Best pace"
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Label {
                            color: Chart.colors.muted
                            font.pixelSize: Theme.fontSizeExtraSmall
                            text: modelData ? F.shortDate(modelData.date) : ""
                        }
                    }
                    Label {
                        anchors.right: arrow.left
                        anchors.rightMargin: Theme.paddingMedium
                        anchors.verticalCenter: parent.verticalCenter
                        color: Chart.colors.good
                        font.bold: true
                        text: !modelData ? "" : index === 0 ? (modelData.meters/1000).toFixed(2)+" km"
                              : F.speed(modelData)+(page.sport==="Ride" ? " km/h" : " min/km")
                    }
                    Glyph {
                        id: arrow
                        symbol: "next"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        ink: Chart.colors.muted
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Chart.colors.rule }
                }
            }
            Label {
                width: parent.width
                wrapMode: Text.Wrap
                color: Chart.colors.muted
                font.pixelSize: Theme.fontSizeExtraSmall
                text: !page.summary.count ? "Your first " + page.sport.toLowerCase() + " will appear here."
                      : "Best " + (page.sport === "Ride" ? "speed" : "pace") + " uses workouts of at least 1 km."
            }
        }
    }
}
