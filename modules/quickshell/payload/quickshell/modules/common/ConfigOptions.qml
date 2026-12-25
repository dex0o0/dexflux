import QtQuick
import Quickshell
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    property QtObject appearance: QtObject {
        property int fakeScreenRounding: 1
    }
    property QtObject overview: QtObject {
        property real scale: 0.15
        property real numOfRows: 2
        property real numOfCols: 5
        property bool showXwaylandIndicator: true
        property real windowPadding: 6
        property real position: 1
        property real workspaceNumberSize: 120
    }
    property QtObject resources: QtObject {
        property int updateInterval: 3000
    }
    property QtObject hacks: QtObject {
        property int arbitraryRaceConditionDelay: 20
    }
    property QtObject apps: QtObject {
        property string terminal: "foot"
        property string shell: "zsh"
    }
    property QtObject search: QtObject {
        property bool searchEnabled: true
        property bool sloppy: false
        property int nonAppResultDelay: 30
        property string engineBaseUrl: "https://www.google.com/search?q="
        property list<string> excludedSites: []
        property QtObject prefix: QtObject {
            property string action: "/"
            property string clipboard: ";"
            property string emojis: ":"
        }
    }
    property QtObject bar: QtObject {
        property bool bottom: false
    }
}
