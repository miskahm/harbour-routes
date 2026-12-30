import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Column {
    id: countdown
    property bool compact: false
    visible: tracker.countdown > 0 || (tracker.running && tracker.live.sport === "Run" && tracker.live.ms < 900)
    spacing: compact ? Theme.paddingSmall : Theme.paddingLarge
    Label {
        width: parent.width
        text: tracker.countdown ? "Run starts in" : "Run"
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: countdown.compact ? Theme.fontSizeTiny : Theme.fontSizeMedium
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.4
        color: Chart.colors.muted
    }
    Label {
        width: parent.width
        text: tracker.countdown ? String(tracker.countdown) : "Go!"
        horizontalAlignment: Text.AlignHCenter
        color: tracker.countdown ? Chart.colors.ink : Chart.colors.good
        font.pixelSize: countdown.compact ? Theme.fontSizeHuge * 1.3 : Theme.fontSizeHuge * 3
        fontSizeMode: Text.HorizontalFit
        font.family: Theme.fontFamilyHeading
    }
    RouteButton {
        width: parent.width * 0.5
        accent: Chart.colors.ink
        visible: !countdown.compact && tracker.countdown > 0
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Cancel"
        onClicked: tracker.cancelStart()
    }
    Label {
        width: parent.width
        visible: countdown.compact && tracker.countdown > 0
        text: "Cancel"
        color: Chart.colors.wake
        font.pixelSize: Theme.fontSizeTiny
        horizontalAlignment: Text.AlignHCenter
    }
}
