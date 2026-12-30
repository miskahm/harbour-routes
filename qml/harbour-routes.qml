import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as F

ApplicationWindow {
    allowedOrientations: Orientation.Portrait
    initialPage: Component { Home { objectName: "home" } }
    cover: Component {
        CoverBackground {
            property var w: tracker.live.id ? tracker.live : F.week(tracker.history)
            Column {
                width: parent.width
                y: Theme.paddingLarge
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tracker.live.id ? (tracker.running ? w.sport : "Paused") : "Last 7 days"
                    font.pixelSize: Theme.fontSizeSmall
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: (w.meters/1000).toFixed(2)
                    font.pixelSize: Theme.fontSizeHuge
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: Theme.fontSizeSmall
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "km"
                    color: Theme.highlightColor
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: F.duration(w.ms)
                }
            }
            CoverActionList {
                enabled: tracker.live.id > 0
                CoverAction {
                    iconSource: tracker.running ? "image://theme/icon-cover-pause" : "image://theme/icon-cover-play"
                    onTriggered: tracker.running ? tracker.pause() : tracker.resume()
                }
            }
        }
    }
}
