import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart
import Routes 1.0

Item {
    id: panel
    property alias points: map.points
    property alias follow: map.follow
    property alias region: map.region
    property bool interactive: false
    signal expand()
    function zoom(delta) { map.zoom(delta) }
    function reset() { map.reset() }
    Connections { target: mapStore; onMapsChanged: map.reload() }
    OfflineMap {
        id: map
        anchors.fill: parent
    }
    Label {
        anchors.centerIn: parent
        visible: !panel.points.length
        text: !panel.follow ? "No GPS points" : panel.region.lat !== undefined ? "Approximate area" : "Waiting for location"
        color: Chart.colors.ink2
        font.pixelSize: Theme.fontSizeSmall
    }
    Rectangle {
        visible: !panel.interactive && panel.points.length > 0
        color: Theme.rgba(Chart.colors.bg, 0.85)
        width: hint.width + Theme.paddingLarge
        height: hint.height + Theme.paddingMedium
        Label {
            id: hint
            anchors.centerIn: parent
            text: "Tap to expand"
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Chart.colors.ink
        }
    }
    MouseArea {
        anchors.fill: parent
        property real startX
        property real startY
        preventStealing: panel.interactive
        onPressed: { startX=mouse.x; startY=mouse.y }
        onReleased: if (panel.interactive) map.moveBy(mouse.x-startX,mouse.y-startY)
        onClicked: if (!panel.interactive) panel.expand()
        onDoubleClicked: if (panel.interactive) map.zoom(1)
    }
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        color: Theme.rgba(Chart.colors.bg, 0.85)
        width: credit.width + Theme.paddingMedium
        height: credit.height + Theme.paddingSmall
        Label {
            id: credit
            anchors.centerIn: parent
            text: "© OpenStreetMap contributors · ODbL"
            font.pixelSize: Theme.fontSizeTiny
            color: Chart.colors.ink
        }
    }
}
