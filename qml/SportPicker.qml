import QtQuick 2.6
import Sailfish.Silica 1.0

SegmentedControl {
    property string sport
    signal picked(string choice)
    model: ["Run", "Walk", "Ride", "Hike"]
    currentIndex: model.indexOf(sport)
    onSelected: picked(model[index])
}
