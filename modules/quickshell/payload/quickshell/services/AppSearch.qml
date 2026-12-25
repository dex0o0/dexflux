pragma Singleton

import "root:/modules/common"
import "root:/modules/common/functions/fuzzysort.js" as Fuzzy
import "root:/modules/common/functions/levendist.js" as Levendist
import Quickshell

Singleton {
    id: root
    property bool sloppySearch: ConfigOptions.search.sloppy
    property real scoreThreshold: 0.2
    property var substitutions: ({
        "code-url-handler": "visual-studio-code",
        "Code": "visual-studio-code",
        "gnome-tweaks": "org.gnome.tweaks",
        "pavucontrol-qt": "pavucontrol",
        "wps": "wps-office2019-kprometheus",
        "wpsoffice": "wps-office2019-kprometheus",
        "footclient": "foot",
        "zen": "zen-browser"
    })
    property var regexSubstitutions: [
        { regex: /^steam_app_(\d+)$/, replace: "steam_icon_$1" },
        { regex: /Minecraft.*/, replace: "minecraft" },
        { regex: /.*polkit.*/, replace: "system-lock-screen" },
        { regex: /gcr.prompter/, replace: "system-lock-screen" }
    ]

    readonly property var list: Array.from(DesktopEntries.applications.values)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var preppedNames: list.map(entry => ({
        name: Fuzzy.prepare(entry.name + " "),
        entry
    }))

    function fuzzyQuery(search) {
        if (root.sloppySearch) {
            return list.map(entry => ({
                entry,
                score: Levendist.computeScore(entry.name.toLowerCase(), search.toLowerCase())
            })).filter(item => item.score > root.scoreThreshold)
                .sort((a, b) => b.score - a.score)
                .map(item => item.entry)
        }
        return Fuzzy.go(search, preppedNames, { all: true, key: "name" })
            .map(result => result.obj.entry)
    }

    function iconExists(iconName) {
        return !!iconName && Quickshell.iconPath(iconName, true).length > 0 &&
            !iconName.includes("image-missing")
    }

    function guessIcon(str) {
        if (!str) return "image-missing"
        if (substitutions[str]) return substitutions[str]
        for (const substitution of regexSubstitutions) {
            const replaced = str.replace(substitution.regex, substitution.replace)
            if (replaced !== str) return replaced
        }
        if (iconExists(str)) return str
        let candidate = str.split(".").slice(-1)[0].toLowerCase()
        if (iconExists(candidate)) return candidate
        candidate = str.toLowerCase().replace(/\s+/g, "-")
        if (iconExists(candidate)) return candidate
        const results = root.fuzzyQuery(str)
        if (results.length > 0 && iconExists(results[0].icon)) return results[0].icon
        return str
    }
}