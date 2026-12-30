import QtQuick 2.6
import Sailfish.Silica 1.0

ApplicationWindow {
    id: window
    property string selectedSport: tracker.live.sport || "Run"
    allowedOrientations: Orientation.Portrait
    initialPage: Component {
        Home {
            objectName: "home"
            sport: window.selectedSport
            onSportSelected: window.selectedSport = choice
        }
    }
    cover: Component { CoverPage { sport: window.selectedSport } }
}
