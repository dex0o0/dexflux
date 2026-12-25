pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common/functions/file_utils.js" as FileUtils
import Qt.labs.platform
import QtQuick
import Quickshell

Singleton {
    readonly property string config: FileUtils.trimFileProtocol(StandardPaths.standardLocations(StandardPaths.ConfigLocation)[0])
    readonly property string state: FileUtils.trimFileProtocol(StandardPaths.standardLocations(StandardPaths.StateLocation)[0])
    readonly property string gen_cache: FileUtils.trimFileProtocol(StandardPaths.standardLocations(StandardPaths.GenericCacheLocation)[0])
    readonly property string gen_data: FileUtils.trimFileProtocol(StandardPaths.standardLocations(StandardPaths.GenericDataLocation)[0])

    // Read-only named configuration source.
    readonly property string shellRoot: `${config}/quickshell/dexflux`

    // Mutable settings stay outside DexFlux's installed module tree.
    readonly property string userConfig: `${config}/dexflux/quickshell`
    readonly property string shellConfigPath: `${userConfig}/config.json`

    // Keep using the user's existing generated material palette, read-only.
    readonly property string generatedMaterialThemePath: `${config}/quickshell/qml_color.json`

    // Per-monitor palettes are generated in the user cache, never in the module payload.
    readonly property string wallpaperPaletteCache: `${gen_cache}/dexflux/wallpaper-palettes`
    readonly property string wallpaperPaletteScriptPath: `${gen_data}/dexflux/modules/wallpaper-sync/wallpaper-palette.py`

    readonly property string cliphistDecode: `${gen_cache}/dexflux/quickshell/cliphist`
    readonly property string cavaConfigPath: `${shellRoot}/modules/spectrum/cava.conf`
    readonly property string wallpaperSwitchScriptPath: `${config}/hypr/UserScripts/WallpaperSelect.sh`

    function monitorPalettePath(name) {
        if (typeof name !== "string" || !/^[A-Za-z0-9_.-]+$/.test(name) || name === "." || name === "..")
            return `${wallpaperPaletteCache}/invalid-monitor.json`
        return `${wallpaperPaletteCache}/${name}.json`
    }
}
