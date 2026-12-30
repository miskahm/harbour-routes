import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Page {
    id: page
    objectName: "offlineMaps"
    backgroundColor: Chart.colors.bg
    property alias query: search.text
    property alias filterIndex: filter.currentIndex
    property var regions: mapStore.regions
    property var groups: {
        var labels = []
        for (var i = 0; i < regions.length; ++i)
            if (labels.indexOf(regions[i].group) < 0) labels.push(regions[i].group)
        return ["All regions", "Installed"].concat(labels.sort())
    }
    property var results: {
        var terms = query.toLowerCase().trim().split(/\s+/)
        var found = []
        for (var i = 0; i < regions.length; ++i) {
            var row = regions[i]
            if (filterIndex === 1 && !row.installed) continue
            if (filterIndex > 1 && row.group !== groups[filterIndex]) continue
            var text = (row.name + " " + row.area + " " + row.id).toLowerCase()
            var matches = true
            for (var t = 0; t < terms.length; ++t)
                if (text.indexOf(terms[t]) < 0) { matches = false; break }
            if (matches) found.push(row)
        }
        return found
    }
    function fileSize(bytes) {
        if (bytes < 1048576) return Math.ceil(bytes/1024) + " KiB"
        if (bytes < 1073741824) return (bytes/1048576).toFixed(1) + " MiB"
        return (bytes/1073741824).toFixed(2) + " GiB"
    }
    PageTitleBar {
        id: bar
        x: Theme.horizontalPageMargin
        width: parent.width - 2*x
        title: "Offline maps"
        detail: page.results.length + (page.results.length === 1 ? " map" : " maps")
    }
    function confirmRemoval(country, id) {
        pageStack.push(removeDialog, {country:country, key:id})
    }
    SearchField {
        id: search
        width: parent.width
        anchors.top: bar.bottom
        placeholderText: "Search countries and regions"
        EnterKey.onClicked: focus = false
    }
    ComboBox {
        id: filter
        anchors.top: search.bottom
        width: parent.width
        label: "Show"
        currentIndex: 0
        menu: ContextMenu {
            Repeater {
                model: page.groups
                MenuItem { text: modelData }
            }
        }
    }
    Label {
        id: feedback
        anchors.top: filter.bottom
        x: Theme.horizontalPageMargin
        width: parent.width - 2*x
        height: text.length ? implicitHeight + Theme.paddingMedium : 0
        wrapMode: Text.Wrap
        text: mapStore.active ? "Downloading · " + Math.floor(mapStore.progress * 100) + "%   ·   Tap to cancel"
                              : mapStore.message
        MouseArea { anchors.fill: parent; enabled: !!mapStore.active; onClicked: mapStore.cancel() }
        color: Chart.colors.ink
        font.pixelSize: Theme.fontSizeSmall
    }
    SilicaListView {
        anchors { top: feedback.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true
        model: page.results
        ViewPlaceholder {
            enabled: page.results.length === 0
            text: filter.currentIndex === 1 && !page.query ? "No installed maps" : "No matching maps"
        }
        header: Column {
            width: page.width
            spacing: Theme.paddingMedium
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                wrapMode: Text.Wrap
                color: Chart.colors.ink2
                font.pixelSize: Theme.fontSizeSmall
                text: "Keep Routes open while downloading. Sizes are estimates."
            }
        }
        delegate: Item {
            property bool downloading: mapStore.active === modelData.id
            Rectangle { x: Theme.horizontalPageMargin; width: parent.width-2*x; height: 1; color: Chart.colors.rule; anchors.bottom: parent.bottom }
            width: page.width
            height: Math.max(info.height, action.height) + 2*Theme.paddingMedium
            Column {
                id: info
                x: Theme.horizontalPageMargin
                width: action.x - x - Theme.paddingSmall
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    width: parent.width
                    text: modelData.name
                    color: Chart.colors.ink
                    wrapMode: Text.Wrap
                }
                Label {
                    width: parent.width
                    text: modelData.id === "world/world" ? "Coastlines only" : modelData.area
                    color: Chart.colors.muted
                    font.pixelSize: Theme.fontSizeExtraSmall
                    wrapMode: Text.Wrap
                }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: modelData.installed ? Chart.colors.good : Chart.colors.muted
                    text: (downloading ? Math.floor(mapStore.progress*100) + "% of "
                          : modelData.installed ? "Installed · " : "")
                          + page.fileSize(modelData.bytes)
                }
            }
            RouteButton {
                compact: true
                accent: modelData.installed ? Chart.colors.ink2 : Chart.colors.good
                id: action
                width: page.width * 0.34
                anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                enabled: !mapStore.active || downloading
                text: downloading ? "Cancel" : modelData.installed ? "Remove" : "Download"
                onClicked: {
                    if (downloading) mapStore.cancel()
                    else if (modelData.installed) page.confirmRemoval(modelData.name + " · " + modelData.area, modelData.id)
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
            text: "© OpenStreetMap contributors · ODbL 1.0\nopenstreetmap.org/copyright · Mapsforge"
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
