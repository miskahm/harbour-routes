import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Dialog {
    id: dialog
    backgroundColor: Chart.colors.bg
    property bool discard: false
    property int workoutId: 0
    acceptDestinationAction: PageStackAction.Pop
    acceptDestination: pageStack.find(function(p) { return p.objectName === "home" })
    onAccepted: {
        if (discard) tracker.finish(false)
        else tracker.remove(workoutId)
    }
    Column {
        width: parent.width
        DialogHeader { title: dialog.discard ? "Discard recording?" : "Delete workout?" }
        Label {
            x: Theme.horizontalPageMargin
            width: parent.width-2*x
            wrapMode: Text.Wrap
            text: "The recording and all its GPS points will be deleted permanently. Shared files and exports stay in Documents."
        }
    }
}
