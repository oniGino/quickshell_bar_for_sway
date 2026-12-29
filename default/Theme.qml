pragma Singleton
import QtQuick

QtObject {
    id: theme

    readonly property SystemPalette palette: SystemPalette {
        colorGroup: SystemPalette.Active
    }

    // Spacing & margins
    readonly property int barHeight: 34
    readonly property int barHorizontalMargin: 12
    readonly property int sectionSpacing: 10
    readonly property int widgetPaddingX: 10
    readonly property int widgetPaddingY: 4
    readonly property int traySpacing: 8
    readonly property int popupMarginX: 6
    readonly property int popupMarginY: 6

    // Shapes & borders
    readonly property int barRadius: 0
    readonly property int groupRadius: 8
    readonly property int pillRadius: 5
    readonly property int popupRadius: 8
    readonly property int menuItemRadius: 5
    readonly property int groupBorderWidth: 1
    readonly property int popupBorderWidth: 1
    readonly property real itemSpacing: 4
    readonly property real itemHorizontalPadding: 8

    readonly property color otherMonitorBorderColor: "#f59e0b"
    readonly property int iconSize: 16
    
    // Font sizes
    readonly property int workspaceFontSize: 12
    readonly property int activeWindowFontSize: 12
    readonly property int clockFontSize: 12
    readonly property int menuFontSize: 13
    readonly property int tooltipTitleFontSize: 12
    readonly property int tooltipBodyFontSize: 11

    // Colors (Qt palette base + shaded container tweaks)
    readonly property color barBackground: palette.window
    readonly property color textColor: palette.windowText
    readonly property color mutedTextColor: palette.mid
    readonly property color highlightColor: palette.highlight
    readonly property color highlightedTextColor: palette.highlightedText
    readonly property color borderColor: palette.mid
    readonly property color groupBoxBackground: Qt.darker(palette.window, 2.94)
    readonly property color workspaceItemBackground: Qt.darker(palette.window, 1.06)
    readonly property color activeWorkspaceBackground: palette.button
    readonly property color hoverWorkspaceBackground: Qt.lighter(palette.window, 1.16)
    readonly property color urgentWorkspaceBackground: palette.midlight
    readonly property color urgentTextColor: palette.highlightedText
    readonly property color popupBackground: Qt.darker(palette.window, 1.08)
    readonly property color menuHoverBackground: palette.highlight


    // Bar placement ("top" or "bottom")
    readonly property string barPosition: "bottom"
    readonly property bool barAtBottom: barPosition === "bottom"
}