pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Read-only access to Hyprland client and monitor data used by the overview.
 */
Singleton {
    id: root
    property var windowList: []
    property var addresses: []
    property var windowByAddress: ({})
    property var monitors: []

    function updateWindowList() {
        if (!getClients.running) getClients.running = true
        if (!getMonitors.running) getMonitors.running = true
    }

    Component.onCompleted: updateWindowList()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name in [
                "activewindow", "focusedmon", "monitoradded",
                "createworkspace", "destroyworkspace", "moveworkspace",
                "activespecial", "movewindow", "windowtitle"
            ]) return
            root.updateWindowList()
        }
    }

    Process {
        id: getClients
        command: ["bash", "-c", "hyprctl clients -j | jq -c"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const clients = JSON.parse(data)
                    root.windowList = clients
                    const byAddress = {}
                    for (const win of clients) byAddress[win.address] = win
                    root.windowByAddress = byAddress
                    root.addresses = clients.map(win => win.address)
                } catch (error) {
                    console.error("[HyprlandData] Invalid clients response:", error)
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("[HyprlandData] hyprctl clients failed:", code, status)
        }
    }

    Process {
        id: getMonitors
        command: ["bash", "-c", "hyprctl monitors -j | jq -c"]
        stdout: SplitParser {
            onRead: data => {
                try { root.monitors = JSON.parse(data) }
                catch (error) { console.error("[HyprlandData] Invalid monitor response:", error) }
            }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("[HyprlandData] hyprctl monitors failed:", code, status)
        }
    }
}