import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/modules/common/functions/string_utils.js" as StringUtils
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland

RippleButton {
    id: root
    property var entry
    property string query: ""
    property bool entryShown: entry?.shown ?? true
    property string itemType: entry?.type ?? ""
    property string itemName: entry?.name ?? ""
    property string itemIcon: entry?.icon ?? ""
    property var itemExecute: entry?.execute
    property string fontType: entry?.fontType ?? "uiFont"
    property string itemClickActionName: entry?.clickActionName ?? ""
    property string bigText: entry?.bigText ?? ""
    property string materialSymbol: entry?.materialSymbol ?? ""
    property string cliphistRawString: entry?.cliphistRawString ?? ""
    property bool keyboardDown: false
    property int horizontalMargin: 10
    property int buttonHorizontalPadding: 10
    property int buttonVerticalPadding: 5

    function highlightContent(content, search) {
        const source = StringUtils.escapeHtml(String(content ?? ""));
        if (!search || fontType === "codeFont") return source;
        const cleanQuery = String(search).toLowerCase();
        const cleanContent = String(content ?? "");
        let result = "";
        let cursor = 0;
        let queryIndex = 0;
        for (let i = 0; i < cleanContent.length && queryIndex < cleanQuery.length; i++) {
            if (cleanContent[i].toLowerCase() !== cleanQuery[queryIndex]) continue;
            result += StringUtils.escapeHtml(cleanContent.slice(cursor, i));
            result += `<u><font color="${Appearance.colors.colPrimary}">${StringUtils.escapeHtml(cleanContent[i])}</font></u>`;
            cursor = i + 1;
            queryIndex++;
        }
        if (queryIndex !== cleanQuery.length) return source;
        result += StringUtils.escapeHtml(cleanContent.slice(cursor));
        return result;
    }

    property string displayContent: highlightContent(itemName, query)
    visible: entryShown
    implicitHeight: rowLayout.implicitHeight + buttonVerticalPadding * 2
    implicitWidth: rowLayout.implicitWidth + buttonHorizontalPadding * 2
    buttonRadius: Appearance.rounding.normal
    colBackground: (down || keyboardDown) ? Appearance.colors.colLayer1Active :
        ((hovered || focus) ? Appearance.colors.colLayer1Hover :
        ColorUtils.transparentize(Appearance.m3colors.m3layerBackground3, 1))
    colBackgroundHover: Appearance.colors.colLayer1Hover
    colRipple: Appearance.colors.colLayer1Active

    background {
        anchors.fill: root
        anchors.leftMargin: root.horizontalMargin
        anchors.rightMargin: root.horizontalMargin
    }

    PointingHandInteraction {}
    onClicked: {
        if (typeof itemExecute === "function") itemExecute()
        Hyprland.dispatch("global quickshell:overviewClose")
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = true
            clicked()
            event.accepted = true
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = false
            event.accepted = true
        }
    }

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.leftMargin: root.horizontalMargin + root.buttonHorizontalPadding
        anchors.rightMargin: root.horizontalMargin + root.buttonHorizontalPadding
        spacing: iconLoader.sourceComponent === null ? 0 : 10

        Loader {
            id: iconLoader
            active: true
            sourceComponent: root.materialSymbol !== "" ? materialSymbolComponent :
                root.bigText ? bigTextComponent :
                root.itemIcon !== "" ? iconImageComponent : null
        }
        Component {
            id: iconImageComponent
            IconImage {
                source: Quickshell.iconPath(root.itemIcon, "image-missing")
                width: 35
                height: 35
            }
        }
        Component {
            id: materialSymbolComponent
            MaterialSymbol {
                text: root.materialSymbol
                iconSize: 30
                color: Appearance.m3colors.m3surfaceText
            }
        }
        Component {
            id: bigTextComponent
            StyledText {
                text: root.bigText
                font.pixelSize: Appearance.font.pixelSize.textLarge
                color: Appearance.m3colors.m3surfaceText
            }
        }

        ColumnLayout {
            id: contentColumn
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0
            StyledText {
                font.pixelSize: Appearance.font.pixelSize.textSmall
                color: Appearance.colors.colSubtext
                visible: root.itemType !== "" && root.itemType !== qsTr("App")
                text: root.itemType
            }
            RowLayout {
                Loader {
                    visible: root.itemName === Quickshell.clipboardText && root.cliphistRawString !== ""
                    active: visible
                    sourceComponent: Rectangle {
                        implicitWidth: activeText.implicitHeight
                        implicitHeight: activeText.implicitHeight
                        radius: Appearance.rounding.full
                        color: Appearance.colors.colPrimary
                        MaterialSymbol {
                            id: activeText
                            anchors.centerIn: parent
                            text: "check"
                            font.pixelSize: Appearance.font.pixelSize.textMedium
                            color: Appearance.m3colors.m3accentPrimaryText
                        }
                    }
                }
                StyledText {
                    id: nameText
                    Layout.fillWidth: true
                    textFormat: Text.StyledText
                    font.pixelSize: Appearance.font.pixelSize.textBase
                    font.family: Appearance.font.family[root.fontType]
                    color: Appearance.m3colors.m3surfaceText
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                    text: root.displayContent
                }
            }
            Loader {
                active: root.cliphistRawString && /^\d+\t\[\[.*binary data.*\d+x\d+.*\]\]$/.test(root.cliphistRawString)
                sourceComponent: CliphistImage {
                    Layout.fillWidth: true
                    entry: root.cliphistRawString
                    maxWidth: contentColumn.width
                    maxHeight: 140
                }
            }
        }

        StyledText {
            Layout.fillWidth: false
            visible: root.hovered || root.focus
            font.pixelSize: Appearance.font.pixelSize.textMedium
            color: Appearance.colors.colSubtext
            horizontalAlignment: Text.AlignRight
            text: root.itemClickActionName
        }
    }
}