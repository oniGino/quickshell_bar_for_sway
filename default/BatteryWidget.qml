import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property var dev: UPower.displayDevice
    readonly property bool hasBattery: Boolean(dev && (dev.isLaptopBattery || dev.isPresent || dev.percentage > 0))
    readonly property bool isCharging: Boolean(dev && dev.state === UPowerDeviceState.Charging)
    readonly property bool isPluggedIn: !UPower.onBattery || isCharging

    readonly property int chargePercent: {
        if (!hasBattery || typeof dev.percentage !== "number") return 0
        const raw = dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage
        return Math.max(0, Math.min(100, Math.round(raw)))
    }

    readonly property string compactLabel: {
        if (!hasBattery) return isPluggedIn ? "AC" : "No Bat"
        const plugTag = isCharging ? "+" : (isPluggedIn ? " AC" : "")
        return chargePercent + "%" + plugTag
    }

    readonly property string batIconSource: {
        if (dev && dev.iconName) {
            const p = Quickshell.iconPath(String(dev.iconName), true)
            if (p && p.length > 0) return p
        }
        const fallback = isCharging
            ? ["battery-charging-symbolic", "battery-full-charged-symbolic", "battery-symbolic"]
            : ["battery-symbolic", "battery-full-symbolic"]
        for (let i = 0; i < fallback.length; i++) {
            const p = Quickshell.iconPath(fallback[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    function formatDuration(seconds) {
        if (typeof seconds !== "number" || seconds <= 0) return ""
        const totalMins = Math.round(seconds / 60)
        const hours = Math.floor(totalMins / 60)
        const mins = totalMins % 60
        if (hours > 0) return hours + "h " + mins + "m"
        return mins + "m"
    }

    readonly property string tooltipDetails: {
        const lines = []
        lines.push("Power Source: " + (isPluggedIn ? "Plugged In (AC)" : "On Battery"))
        if (hasBattery) {
            lines.push("Charge: " + chargePercent + "%")
            if (isCharging) {
                lines.push("Status: Charging")
                const fullStr = formatDuration(dev.timeToFull)
                if (fullStr) lines.push("Time to full: " + fullStr)
            } else if (!isPluggedIn) {
                lines.push("Status: Discharging")
                const emptyStr = formatDuration(dev.timeToEmpty)
                if (emptyStr) lines.push("Time remaining: " + emptyStr)
            } else {
                lines.push("Status: Charged / Idle")
            }
        } else {
            lines.push("Battery: Not detected")
        }
        return lines.join("\n")
    }

    implicitWidth: batBox.implicitWidth
    implicitHeight: batBox.implicitHeight

    Rectangle {
        id: batBox
        implicitWidth: batRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: batMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: (root.hasBattery && !root.isPluggedIn && root.chargePercent <= 15)
            ? Theme.urgentWorkspaceBackground
            : Theme.borderColor

        RowLayout {
            id: batRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.batIconSource.length > 0
                source: root.batIconSource
                implicitSize: Theme.iconSize
                width: Theme.iconSize
                height: Theme.iconSize
            }

            Text {
                text: root.compactLabel
                color: Theme.textColor
                font.pixelSize: Theme.clockFontSize
            }
        }

        MouseArea {
            id: batMouse
            anchors.fill: parent
            hoverEnabled: true

            onEntered: {
                const pos = batBox.mapToItem(root.parentWindow.contentItem, 0, batBox.height)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
            }

            onExited: {
                root.isHovered = false
            }
        }
    }

    PanelWindow {
        id: batTooltipWindow
        visible: root.isHovered && root.tooltipDetails.length > 0
        anchors {
            top: !Theme.barAtBottom
            bottom: Theme.barAtBottom
            left: true
        }
        margins {
            top: root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight
            left: root.tooltipLeftMargin
        }
        implicitWidth: Math.min(300, Math.max(150, batTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, batTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: batTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.isPluggedIn ? "Power: Plugged In" : "Power: Battery"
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