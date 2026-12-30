import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F

Page {
    id: page
    backgroundColor: "#0a1d28"
    property string sport: "Run"
    property var summary: F.progress(tracker.history, sport, new Date())
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge
        Column {
            id: content
            width: parent.width
            spacing: Theme.paddingLarge
            PageHeader { title: "Progress" }
            Row {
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
                    }
                }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "ALL TIME"
                color: "#67edcd"
                font.pixelSize: Theme.fontSizeSmall
            }
            Stats { width: parent.width; workout: page.summary }
            SectionHeader { text: "Weekly distance  ·  km" }
            Row {
                width: parent.width-2*x
                x: Theme.horizontalPageMargin
                Repeater {
                    model: page.summary.weeks
                    delegate: Item {
                        width: parent.width/8
                        height: page.width*0.42
                        Rectangle {
                            id: bar
                            anchors.bottom: week.top
                            anchors.bottomMargin: Theme.paddingSmall
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width*0.6
                            height: 2+modelData.meters/page.summary.max*parent.height*0.62
                            color: index===7 ? "#ffb562" : "#67edcd"
                        }
                        Label {
                            anchors.bottom: bar.top
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: Theme.fontSizeExtraSmall
                            fontSizeMode: Text.HorizontalFit
                            color: "#ecf6f5"
                            text: modelData.meters ? (modelData.meters/1000).toFixed(1) : ""
                        }
                        Label {
                            id: week
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            anchors.bottom: parent.bottom
                            font.pixelSize: Theme.fontSizeTiny
                            fontSizeMode: Text.HorizontalFit
                            color: "#9bc0c6"
                            text: modelData.label
                        }
                    }
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                wrapMode: Text.Wrap
                color: "#9bc0c6"
                font.pixelSize: Theme.fontSizeSmall
                text: "Weeks start on Monday. Orange shows this week."
            }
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
        VerticalScrollDecorator {}
    }
}
