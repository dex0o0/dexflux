import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property bool enabled: true
    property var levels: Array(64).fill(0)

    IpcHandler {
        target: "spectrum"
        function toggle(): void { root.enabled = !root.enabled }
        function enable(): void { root.enabled = true }
        function disable(): void { root.enabled = false }
    }

    // Poll the read-only Awww provider. The helper regenerates a monitor palette
    // only when that monitor's wallpaper path or file metadata changes.
    Process {
        id: paletteRefresh
        command: ["python3", Directories.wallpaperPaletteScriptPath, "--refresh"]
        running: root.enabled
        stdout: SplitParser { onRead: data => console.info("WALLPAPER PALETTE:", data) }
        stderr: SplitParser { onRead: data => console.warn("WALLPAPER PALETTE:", data) }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.enabled
        onTriggered: {
            if (!paletteRefresh.running)
                paletteRefresh.running = true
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
            id: screenPanel
            required property var modelData
            screen: modelData
            readonly property string monitorName: modelData.name
            property color primaryColor: "#CBA6F7"
            property color secondaryColor: "#E5B6F2"

            function resetPalette() {
                primaryColor = "#CBA6F7"
                secondaryColor = "#E5B6F2"
            }

            function applyPalette(contents) {
                try {
                    const palette = JSON.parse(contents)
                    if (palette.monitor !== monitorName ||
                        !/^#[0-9a-fA-F]{6}$/.test(palette.accentPrimary ?? "") ||
                        !/^#[0-9a-fA-F]{6}$/.test(palette.spectrumSecondary ?? "")) {
                        resetPalette()
                        return
                    }
                    primaryColor = palette.accentPrimary
                    secondaryColor = palette.spectrumSecondary
                } catch (error) {
                    console.warn("SPECTRUM: invalid monitor palette for", monitorName, error)
                    resetPalette()
                }
            }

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

            implicitHeight: 150
            color: "transparent"
            WlrLayershell.namespace: "quickshell:spectrum"
            WlrLayershell.layer: WlrLayer.Background
            anchors { left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore

            FileView {
                id: monitorPalette
                path: Qt.resolvedUrl(Directories.monitorPalettePath(screenPanel.monitorName))
                watchChanges: true
                onFileChanged: reload()
                onLoaded: screenPanel.applyPalette(text())
                onLoadFailed: error => {
                    screenPanel.resetPalette()
                    console.info("SPECTRUM: using fallback palette for", screenPanel.monitorName, error)
                }
            }

            Timer {
                interval: 5000
                repeat: true
                running: true
                onTriggered: monitorPalette.reload()
            }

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
                                color: screenPanel.spectrumColor(index)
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
