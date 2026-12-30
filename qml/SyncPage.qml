import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import "Format.js" as F

Page {
    id: page
    property var snapshot: exchange.read()
    property string result
    property var rows: snapshot.rows || []
    function refresh() { snapshot = exchange.read() }
    onStatusChanged: if (status === PageStatus.Active) refresh()
    Connections {
        target: Qt.application
        onStateChanged: if (Qt.application.state === Qt.ApplicationActive) page.refresh()
    }
    backgroundColor: Chart.colors.bg
    PageTitleBar {
        id: bar
        x: Theme.horizontalPageMargin
        width: parent.width-2*x
        title: "Oura"
        detail: "Local sync"
    }
    SilicaListView {
        anchors { top: bar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: page.rows.slice(1)
        header: Column {
            width: page.width
            spacing: Theme.paddingLarge
            Item { width: 1; height: 1 }
            Card {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                spacing: Theme.paddingMedium
                Row {
                    width: parent.width
                    spacing: Theme.paddingMedium
                    Glyph { symbol: "Oura"; width: Theme.fontSizeLarge }
                    Label {
                        color: Chart.colors.ink
                        font.bold: true
                        text: page.rows.length ? "Ring data  ·  " + F.shortDate(page.rows[0].date) : "Ring data"
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
                RingStats { visible: !!page.rows.length; day: page.rows[0] }
                Label {
                    visible: !page.rows.length
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: "Open Oura, choose Routes, then tap Share ring data. Return here to see your daily summaries."
                    color: Chart.colors.ink2
                    font.pixelSize: Theme.fontSizeSmall
                }
                Row {
                    width: parent.width
                    Label {
                        width: parent.width*0.62
                        anchors.verticalCenter: parent.verticalCenter
                        wrapMode: Text.Wrap
                        text: page.snapshot.status
                        color: Chart.colors.muted
                        font.pixelSize: Theme.fontSizeExtraSmall
                    }
                    RouteButton {
                        width: parent.width*0.38
                        text: "Refresh"
                        compact: true
                        onClicked: page.refresh()
                    }
                }
            }
            Column {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                spacing: Theme.paddingMedium
                SectionTitle { text: "Share with Oura" }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: Chart.colors.ink2
                    text: "Share sport, start date and time, duration and distance. GPS stays private."
                }
                Row {
                    width: parent.width
                    spacing: Theme.paddingSmall
                    RouteButton {
                        primary: true
                        compact: true
                        width: (parent.width-parent.spacing)*0.56
                        text: "Share workouts"
                        onClicked: page.result = exchange.publishWorkouts(tracker.history)
                    }
                    RouteButton {
                        compact: true
                        width: (parent.width-parent.spacing)*0.44
                        text: "Remove file"
                        accent: Chart.colors.ink2
                        onClicked: page.result = exchange.withdraw()
                    }
                }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Chart.colors.muted
                    text: "Sharing replaces your file in Documents/Routes. Other apps with Documents access can read it. Share again after changes."
                }
                Label {
                    visible: text.length > 0
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: page.result
                    color: Chart.colors.good
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
            SectionTitle {
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                text: "Earlier days"
                visible: page.rows.length > 1
            }
            Row {
                visible: page.rows.length > 1
                x: Theme.horizontalPageMargin
                width: parent.width-2*x
                Repeater {
                    model: ["Date","Steps","Active kcal","Sleep"]
                    Label {
                        width: parent.width/4
                        horizontalAlignment: index ? Text.AlignRight : Text.AlignLeft
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: Chart.colors.muted
                        text: modelData
                    }
                }
            }
        }
        delegate: Item {
            id: row
            property var day: modelData
            x: Theme.horizontalPageMargin
            width: page.width-2*x
            height: Theme.itemSizeExtraSmall
            Row {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                Repeater {
                    model: [F.shortDate(row.day.date),row.day.steps,row.day.active_kcal,row.day.sleep]
                    Label {
                        width: parent.width/4
                        horizontalAlignment: index ? Text.AlignRight : Text.AlignLeft
                        fontSizeMode: Text.HorizontalFit
                        font.pixelSize: Theme.fontSizeSmall
                        color: index === 3 ? Chart.colors.light : Chart.colors.ink
                        text: index === 0 ? modelData : typeof modelData === "number" ? Math.round(modelData) : "—"
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Chart.colors.rule }
        }
        VerticalScrollDecorator {}
    }
}
