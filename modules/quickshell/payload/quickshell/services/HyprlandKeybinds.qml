pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import "root:/modules/common/functions/file_utils.js" as FileUtils
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

/**
 * Optional adapter for a user-provided Hyprland keybind parser.
 * It is disabled by default and never installs a parser or reads user files
 * until the user explicitly enables it and provides both paths.
 */
Singleton {
    id: root
    property bool enabled: false
    property string keybindParserPath: ""
    property string defaultKeybindConfigPath: ""
    property string userKeybindConfigPath: ""
    property var defaultKeybinds: ({ children: [] })
    property var userKeybinds: ({ children: [] })
    readonly property var keybinds: ({
        children: [
            ...(defaultKeybinds.children ?? []),
            ...(userKeybinds.children ?? [])
        ]
    })

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.enabled && event.name === "configreloaded") root.refresh()
        }
    }

    function refresh() {
        if (!root.enabled || root.keybindParserPath.length === 0) return
        if (root.defaultKeybindConfigPath.length > 0 && !getDefaultKeybinds.running)
            getDefaultKeybinds.running = true
        if (root.userKeybindConfigPath.length > 0 && !getUserKeybinds.running)
            getUserKeybinds.running = true
    }

    Process {
        id: getDefaultKeybinds
        running: root.enabled && root.keybindParserPath.length > 0 && root.defaultKeybindConfigPath.length > 0
        command: [root.keybindParserPath, "--path", root.defaultKeybindConfigPath]
        stdout: SplitParser {
            onRead: data => {
                try { root.defaultKeybinds = JSON.parse(data) }
                catch (error) { console.error("[HyprlandKeybinds] Invalid default keybind JSON:", error) }
            }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("[HyprlandKeybinds] Default keybind parser failed:", code, status)
        }
    }

    Process {
        id: getUserKeybinds
        running: root.enabled && root.keybindParserPath.length > 0 && root.userKeybindConfigPath.length > 0
        command: [root.keybindParserPath, "--path", root.userKeybindConfigPath]
        stdout: SplitParser {
            onRead: data => {
                try { root.userKeybinds = JSON.parse(data) }
                catch (error) { console.error("[HyprlandKeybinds] Invalid user keybind JSON:", error) }
            }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("[HyprlandKeybinds] User keybind parser failed:", code, status)
        }
    }
}
