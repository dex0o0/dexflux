pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Reads the user's generated material palette. Missing or invalid data leaves
 * the built-in Appearance palette in place.
 */
Singleton {
    id: root
    readonly property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme() {
        themeFileView.reload()
    }

    function applyColors(fileContent) {
        try {
            const json = JSON.parse(fileContent)
            for (const key in json) {
                if (!Object.prototype.hasOwnProperty.call(json, key)) continue
                const camel = key.replace(/_([a-z])/g, match => match[1].toUpperCase())
                const propertyName = "m3" + camel
                if (propertyName in Appearance.m3colors && typeof json[key] === "string")
                    Appearance.m3colors[propertyName] = json[key]
            }
            Appearance.m3colors.darkmode =
                Appearance.m3colors.m3windowBackground.hslLightness < 0.5
        } catch (error) {
            console.warn("[MaterialThemeLoader] Ignoring unavailable or invalid palette:", error)
        }
    }

    Timer {
        id: delayedFileRead
        interval: ConfigOptions.hacks.arbitraryRaceConditionDelay
        repeat: false
        onTriggered: root.applyColors(themeFileView.text())
    }

    FileView {
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: {
            reload()
            delayedFileRead.start()
        }
        onLoaded: {
            const content = text()
            if (content.length > 0) root.applyColors(content)
        }
        onLoadFailed: error => {
            console.info("[MaterialThemeLoader] No generated palette; using built-in colors:", error)
        }
    }
}