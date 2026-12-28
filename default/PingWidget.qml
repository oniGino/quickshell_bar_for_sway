import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight
    property int pollIntervalMs: 5000
    property string targetHost: "1.1.1.1"

    property bool isOnline: false
    property bool hasChecked: false
    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property string pingIconSource: {
        const upNames = [
            "network-idle-symbolic"
        ]
        const downNames = [
            "network-offline-symbolic",
            "network-error-symbolic",
            "dialog-warning-symbolic"
        ]
        const names = isOnline ? upNames : downNames
        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    readonly property string statusText: {
        if (!hasChecked) return "Checking ping..."
        return isOnline ? "Ping Success" : "Ping Failed"
    }

    readonly property string tooltipDetails: {
        const lines = []
        lines.push("Status: " + statusText)
        lines.push("Target: " + targetHost)
        lines.push("Interval: " + Math.round(pollIntervalMs / 1000) + "s")
        lines.push("Click: Recheck now")
        return lines.join("\n")
    }

    implicitWidth: pingBox.implicitWidth
    implicitHeight: pingBox.implicitHeight

    function runPingCheck() {
        if (!pingProc.running) {
            pingProc.running = true
        }
    }

    Process {
        id: pingProc
        command: ["ping", "-c", "1", "-W", "1", "-q", root.targetHost]
        onExited: (exitCode, exitStatus) => {
            root.hasChecked = true
            root.isOnline = (exitCode === 0)
        }
    }

    Timer {
        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.runPingCheck()
    }

    Rectangle {
        id: pingBox
        implicitWidth: pingIcon.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: pingMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: isOnline ? Theme.borderColor : Theme.otherMonitorBorderColor

        IconImage {
            id: pingIcon
            anchors.centerIn: parent
            visible: root.pingIconSource.length > 0
            source: root.pingIconSource
            implicitSize: Theme.iconSize
            Layout.preferredWidth: Theme.iconSize
            Layout.preferredHeight: Theme.iconSize
            opacity: hasChecked ? (isOnline ? 1.0 : 0.85) : 0.5
        }

        MouseArea {
            id: pingMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = pingBox.mapToItem(root.parentWindow.contentItem, 0, 0)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: {
                root.runPingCheck()
            }
        }
    }

    PanelWindow {
        id: pingTooltipWindow
        visible: root.isHovered && root.tooltipDetails.length > 0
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
        implicitWidth: Math.min(260, Math.max(140, pingTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, pingTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: pingTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Network Ping"
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipTitleFontSize
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: root.tooltipDetails
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipBodyFontSize
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}