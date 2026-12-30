import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F
import "Chart.js" as Chart

CoverBackground {
    id: root
    property string sport
    readonly property bool session: tracker.live.id > 0
    readonly property var workout: session ? tracker.live : F.week(tracker.history)
    readonly property real reserved: coverActionArea && coverActionArea.height > 0
                                     ? coverActionArea.height : height * 0.18
    Rectangle { anchors.fill: parent; color: Chart.colors.bg }
    Countdown {
        id: countdown
        compact: true
        width: parent.width
        y: Math.max(0, (root.height - root.reserved - height)/2)
    }
    Column {
        visible: !countdown.visible
        transformOrigin: Item.TopLeft
        scale: Math.max(0.01, Math.min(1, root.width/(Theme.fontSizeTiny*14),
                                      (root.height-root.reserved)/Math.max(1,implicitHeight)))
        width: root.width/scale - 2*Theme.paddingLarge
        x: Theme.paddingLarge*scale
        spacing: Theme.paddingMedium
        Item { width: 1; height: Theme.paddingSmall }
        Label {
            width: parent.width
            text: root.session ? root.workout.sport : "Routes"
            color: Chart.colors.ink
            font.pixelSize: Theme.fontSizeMedium
            font.bold: true
        }
        Metric {
            label: root.session ? "Distance" : "Last 7 days"
            value: (root.workout.meters/1000).toFixed(2)
            unit: "km"
            valueBold: true
            valueColor: Chart.colors.good
            labelColor: Chart.colors.muted
        }
        Metric {
            label: "Active time"
            value: F.duration(root.workout.ms)
            valueSize: Theme.fontSizeLarge
            valueColor: Chart.colors.ink
            labelColor: Chart.colors.muted
        }
        Label {
            width: parent.width
            text: !root.session ? "Start " + root.sport.toLowerCase() : !tracker.running ? "Paused"
                  : tracker.live.accuracy ? "Recording" : "Waiting for GPS"
            color: root.session && (!tracker.running || !tracker.live.accuracy) ? Chart.colors.wake : Chart.colors.good
            font.pixelSize: Theme.fontSizeTiny
            font.bold: true
            font.letterSpacing: 1
            font.capitalization: Font.AllUppercase
            fontSizeMode: Text.HorizontalFit
        }
    }
    CoverActionList {
        enabled: root.status === Cover.Active
        iconBackground: true
        CoverAction {
            objectName: "recordAction"
            iconSource: tracker.countdown ? "image://theme/icon-cover-cancel"
                        : tracker.running ? "image://theme/icon-cover-pause" : "image://theme/icon-cover-play"
            onTriggered: {
                if (tracker.countdown) tracker.cancelStart()
                else if (!root.session) tracker.start(root.sport)
                else if (tracker.running) tracker.pause()
                else tracker.resume()
            }
        }
    }
}
