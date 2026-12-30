import QtQuick 2.6
import Sailfish.Silica 1.0

Column {
    property alias caption: label.text
    property alias value: number.text
    property alias size: number.font.pixelSize
    Label {
        id: number
        width: parent.width
        font.pixelSize: Theme.fontSizeHuge
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: Theme.fontSizeSmall
        horizontalAlignment: Text.AlignHCenter
        color: "#ecf6f5"
    }
    Label {
        id: label
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.fontSizeExtraSmall
        color: "#9bc0c6"
    }
}
