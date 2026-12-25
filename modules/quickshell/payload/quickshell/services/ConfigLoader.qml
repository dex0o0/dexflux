pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import "root:/modules/common/functions/object_utils.js" as ObjectUtils
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Loads the user-owned config file. The loader is read-only: it never creates
 * or rewrites the file. The installer helper creates the initial template.
 */
Singleton {
    id: root
    readonly property string filePath: Directories.shellConfigPath

    function loadConfig() {
        configFileView.reload()
    }

    function applyConfig(fileContent) {
        try {
            const json = JSON.parse(fileContent)
            const options = {}
            let fontConfig = null
            for (const key in json) {
                if (key === "font") fontConfig = json[key]
                else options[key] = json[key]
            }
            ObjectUtils.applyToQtObject(ConfigOptions, options)
            if (fontConfig?.family)
                ObjectUtils.applyToQtObject(Appearance.font.family, fontConfig.family)
            if (fontConfig?.pixelSize)
                ObjectUtils.applyToQtObject(Appearance.font.pixelSize, fontConfig.pixelSize)
        } catch (error) {
            console.error("[ConfigLoader] Invalid user configuration:", error)
        }
    }

    function setLiveConfigValue(nestedKey, value) {
        const keys = nestedKey.split(".")
        const target = keys[0] === "font" ? Appearance : ConfigOptions
        let object = target
        for (let i = 0; i < keys.length - 1; i++) {
            if (!object[keys[i]] || typeof object[keys[i]] !== "object") return
            object = object[keys[i]]
        }
        let converted = value
        if (typeof value === "string") {
            const trimmed = value.trim()
            if (trimmed === "true" || trimmed === "false" || !Number.isNaN(Number(trimmed))) {
                try { converted = JSON.parse(trimmed) } catch (error) { converted = value }
            }
        }
        object[keys[keys.length - 1]] = converted
    }

    FileView {
        id: configFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const content = text()
            if (content.length > 0) root.applyConfig(content)
        }
        onLoadFailed: error => {
            console.warn("[ConfigLoader] User config unavailable; using safe defaults:", error)
        }
    }
}