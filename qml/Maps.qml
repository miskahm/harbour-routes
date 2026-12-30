import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Page {
    id: page
    objectName: "offlineMaps"
    backgroundColor: Chart.colors.bg
    PageTitleBar {
        id: bar
        x: Theme.horizontalPageMargin
        width: parent.width - 2*x
        title: "Offline maps"
        detail: "Nordics & Baltics"
    }
    function confirmRemoval(country, id) {
        pageStack.push(removeDialog, {country:country, key:id})
    }
    Label {
        id: feedback
        anchors.top: bar.bottom
        x: Theme.horizontalPageMargin
        width: parent.width - 2*x
        height: text.length ? implicitHeight + Theme.paddingMedium : 0
        wrapMode: Text.Wrap
        text: mapStore.message
        color: Chart.colors.ink
        font.pixelSize: Theme.fontSizeSmall
    }
    SilicaListView {
        anchors { top: feedback.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true
        model: mapStore.regions
        header: Column {
            width: page.width
            spacing: Theme.paddingMedium
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                wrapMode: Text.Wrap
                color: Chart.colors.ink2
                font.pixelSize: Theme.fontSizeSmall
                text: "Connect the Routes SSH tunnel to download. Installed maps work offline and appear automatically on your routes."
            }
        }
        delegate: Item {
            property bool downloading: mapStore.active === modelData.id
            width: page.width
            height: Math.max(info.height, action.height) + 2*Theme.paddingLarge
            Column {
                id: info
                x: Theme.horizontalPageMargin
                width: action.x - x - Theme.paddingSmall
                anchors.verticalCenter: parent.verticalCenter
                Label { width: parent.width; text: modelData.name; color: Chart.colors.ink }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: modelData.installed ? Chart.colors.good : Chart.colors.muted
                    text: (downloading ? Math.floor(mapStore.progress*100) + "% of "
                          : modelData.installed ? (modelData.sizeMatches ? "Installed · " : "Different edition · ") : "")
                          + (modelData.bytes/1048576).toFixed(1) + " MiB"
                }
            }
            Button {
                id: action
                width: page.width * 0.41
                anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                enabled: !mapStore.active || downloading
                text: downloading ? "Cancel" : modelData.installed ? "Remove" : "Download"
                onClicked: {
                    if (downloading) mapStore.cancel()
                    else if (modelData.installed) page.confirmRemoval(modelData.name, modelData.id)
                    else mapStore.download(modelData.id)
                }
            }
        }
        footer: Label {
            x: Theme.horizontalPageMargin
            width: page.width - 2*x
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Chart.colors.muted
            text: "© OpenStreetMap contributors · ODbL 1.0\nopenstreetmap.org/copyright · Geofabrik extracts"
        }
        VerticalScrollDecorator {}
    }
    Component {
        id: removeDialog
        Dialog {
            property string country
            property string key
            backgroundColor: Chart.colors.bg
            onAccepted: mapStore.remove(key)
            Column {
                width: parent.width
                DialogHeader { title: "Remove " + country + "?" }
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2*x
                    wrapMode: Text.Wrap
                    text: "Only the offline map will be removed. Your saved workouts and GPS tracks will stay on this phone."
                }
            }
        }
    }
}
