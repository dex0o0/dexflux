//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import "./modules/spectrum/"
import "./modules/common/"
import "./modules/overview/"
import "./services/"
import QtQuick
import QtQuick.Controls
import Quickshell

ShellRoot {
    property bool enableOverview: true

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        ConfigLoader.loadConfig()
    }

    Loader {
        active: enableOverview
        sourceComponent: Overview {}
    }

    Spectrum {}
}