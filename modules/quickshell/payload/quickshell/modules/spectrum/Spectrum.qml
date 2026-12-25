import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property bool enabled: true
    property var levels: Array(64).fill(0)
    property color primaryColor: "#CBA6F7"
    property color secondaryColor: "#E5B6F2"

    function spectrumColor(index) {
        const center = 31.5
        const distance = Math.abs(index - center) / center
        const t = Math.pow(distance, 1.35)
        return Qt.rgba(
            secondaryColor.r + (primaryColor.r - secondaryColor.r) * t,
            secondaryColor.g + (primaryColor.g - secondaryColor.g) * t,
            secondaryColor.b + (primaryColor.b - secondaryColor.b) * t,
            1.0
        )
    }

    IpcHandler {
        target: "spectrum"
        function toggle(): void { root.enabled = !root.enabled }
        function enable(): void { root.enabled = true }
        function disable(): void { root.enabled = false }
    }

    FileView {
        id: wallustColors
        path: Qt.resolvedUrl(Directories.generatedMaterialThemePath)
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: error => console.warn("SPECTRUM: optional palette unavailable:", error)
        onLoaded: {
            try {
                const palette = JSON.parse(text())
                if (/^#[0-9a-fA-F]{6}$/.test(palette.accentPrimary ?? ""))
                    root.primaryColor = palette.accentPrimary
                if (/^#[0-9a-fA-F]{6}$/.test(palette.spectrumSecondary ?? ""))
                    root.secondaryColor = palette.spectrumSecondary
                else
                    root.secondaryColor = root.primaryColor
            } catch (error) {
                console.error("SPECTRUM: invalid palette JSON:", error)
            }
        }
    }

    Process {
        id: cava
        command: ["cava", "-p", Directories.cavaConfigPath]
        running: root.enabled
        stdout: SplitParser {
            onRead: data => {
                const values = data.split(";").filter(x => x.length > 0).map(Number)
                if (values.length === 64)
                    root.levels = values.map(x => Math.max(0, Math.min(1000, x)))
            }
        }
        stderr: SplitParser { onRead: data => console.error("CAVA:", data) }
    }

    Variants {
        model: root.enabled ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            implicitHeight: 150
            color: "transparent"
            WlrLayershell.namespace: "quickshell:spectrum"
            WlrLayershell.layer: WlrLayer.Background
            anchors { left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore

            Item {
                anchors.fill: parent
                Row {
                    id: bars
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    width: parent.width * 0.72
                    height: 140
                    spacing: 4
                    Repeater {
                        model: 64
                        delegate: Item {
                            required property int index
                            width: (bars.width - 63 * bars.spacing) / 64
                            height: bars.height

                            Rectangle {
                                width: bar.width + 12
                                height: bar.height + 8
                                x: (parent.width - width) / 2
                                anchors.bottom: parent.bottom
                                radius: width / 2
                                color: bar.color
                                opacity: 0.10
                            }
                            Rectangle {
                                width: bar.width + 6
                                height: bar.height + 4
                                x: (parent.width - width) / 2
                                anchors.bottom: parent.bottom
                                radius: width / 2
                                color: bar.color
                                opacity: 0.20
                            }
                            Rectangle {
                                id: bar
                                width: parent.width
                                height: Math.max(3, 3 + Math.sqrt((root.levels[index] || 0) / 1000) * 117)
                                anchors.bottom: parent.bottom
                                radius: width / 2
                                color: root.spectrumColor(index)
                                Behavior on height {
                                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                                }
                                Behavior on color { ColorAnimation { duration: 400 } }
                            }
                        }
                    }
                }
            }
        }
    }
}
