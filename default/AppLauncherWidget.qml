import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight
    property var launcherCommand: ["quickshell", "-p", "applauncher"]

    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property string launcherIconSource: {
        const names = [
            "view-app-grid-symbolic",
            "app-launcher-symbolic",
            "start-here-symbolic",
            "applications-other-symbolic",
            "system-run-symbolic"
        ]
        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    implicitWidth: launcherBox.implicitWidth
    implicitHeight: launcherBox.implicitHeight

    function launchApp() {
        Quickshell.execDetached(root.launcherCommand)
    }

    Rectangle {
        id: launcherBox
        implicitWidth: launcherRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: launcherMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: Theme.borderColor

        RowLayout {
            id: launcherRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.launcherIconSource.length > 0
                source: root.launcherIconSource
                implicitSize: Theme.iconSize
                Layout.preferredWidth: Theme.iconSize
                Layout.preferredHeight: Theme.iconSize
            }

            Text {
                text: "Apps"
                color: Theme.textColor
                font.pixelSize: Theme.defaultFontSize
            }
        }

        MouseArea {
            id: launcherMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = launcherBox.mapToItem(root.parentWindow.contentItem, 0, 0)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: {
                root.launchApp()
            }
        }
    }

    PanelWindow {
        id: launcherTooltipWindow
        visible: root.isHovered
        anchors {
            top: !Theme.barAtBottom
            bottom: Theme.barAtBottom
            left: true
        }
        margins {
            top: Theme.barAtBottom ? 0 : (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight)
            bottom: Theme.barAtBottom ? (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight) : 0
            left: root.tooltipLeftMargin
        }
        implicitWidth: Math.min(240, Math.max(130, launcherTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, launcherTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: launcherTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Application Menu"
                    color: Theme.textColor
                    font.pixelSize: Theme.defaultFontSize
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: "Click to launch App"
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipBodyFontSize
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}