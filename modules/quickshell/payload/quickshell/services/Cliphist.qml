pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common/functions/fuzzysort.js" as Fuzzy
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var entries: []
    property var pendingEntries: []
    readonly property var preparedEntries: entries.map(entry => ({
        entry: entry,
        search: Fuzzy.prepare(entry.replace(/^\\s*\\S+\\s+/, ""))
    }))

    function fuzzyQuery(query) {
        if (!query || query.trim() === "") return entries.slice(0, 30)
        return Fuzzy.go(query, preparedEntries, { all: true, key: "search" })
            .map(result => result.obj.entry)
            .slice(0, 30)
    }

    function refresh() {
        if (listProcess.running) return
        pendingEntries = []
        listProcess.running = true
    }

    Process {
        id: listProcess
        command: ["cliphist", "list"]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trimEnd()
                if (line.length > 0) root.pendingEntries.push(line)
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) root.entries = root.pendingEntries.slice()
            else console.warn("[Cliphist] cliphist list failed:", exitCode, exitStatus)
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}