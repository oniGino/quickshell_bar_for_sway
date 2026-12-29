import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    property var clickCommand: ["kitty", "bluetui"]

    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: Boolean(adapter && adapter.enabled)

    readonly property var connectedDevices: {
        const list = []
        const raw = (adapter && adapter.devices && adapter.devices.values)
            ? adapter.devices.values
            : (Bluetooth.devices && Bluetooth.devices.values ? Bluetooth.devices.values : [])
        for (let i = 0; i < raw.length; i++) {
            const dev = raw[i]
            if (dev && dev.connected) {
                list.push(dev)
            }
        }
        return list
    }

    readonly property string statusLabel: {
        if (!adapter || !btEnabled) return "Off"
        if (connectedDevices.length === 1) {
            return connectedDevices[0].name || connectedDevices[0].deviceName || "On"
        }
        if (connectedDevices.length > 1) {
            return "On (" + connectedDevices.length + ")"
        }
        return "On"
    }

    readonly property string btIconSource: {
        const names = connectedDevices.length > 0
            ? [
                "bluetooth-active-symbolic",
                "bluetooth-connected-symbolic",
                "bluetooth-active",
                "bluetooth-connected",
                "bluetooth-symbolic",
                "bluetooth",
                "preferences-system-bluetooth-symbolic",
                "preferences-system-bluetooth"
            ]
            : (btEnabled
                ? [
                    "bluetooth-symbolic",
                    "bluetooth",
                    "bluetooth-active-symbolic",
                    "bluetooth-active",
                    "preferences-system-bluetooth-symbolic",
                    "preferences-system-bluetooth"
                ]
                : [
                    "bluetooth-disabled-symbolic",
                    "bluetooth-offline-symbolic",
                    "bluetooth-disabled",
                    "bluetooth-offline",
                    "bluetooth-symbolic",
                    "bluetooth"
                ])

        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    readonly property string tooltipDetails: {
        if (!adapter) return "No Bluetooth adapter found"
        const lines = []
        lines.push("Adapter: " + (adapter.name || adapter.adapterId || "default"))
        lines.push("Power: " + (btEnabled ? "Enabled" : "Disabled"))
        if (connectedDevices.length > 0) {
            const names = connectedDevices.map((d) => {
                const label = d.name || d.deviceName || d.address || "Device"
                if (d.batteryAvailable && typeof d.battery === "number") {
                    const pct = d.battery <= 1 ? Math.round(d.battery * 100) : Math.round(d.battery)
                    return label + " (" + pct + "%)"
                }
                return label
            })
            lines.push("Connected: " + names.join(", "))
        } else if (btEnabled) {
            lines.push("Connected: None")
        }
        return lines.join("\n")
    }

    implicitWidth: btBox.implicitWidth
    implicitHeight: btBox.implicitHeight

    function togglePower() {
        if (root.adapter) {
            root.adapter.enabled = !root.adapter.enabled
        }
    }

    Rectangle {
        id: btBox
        implicitWidth: btRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: btMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: root.connectedDevices.length > 0 ? Theme.highlightColor : Theme.borderColor

        RowLayout {
            id: btRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.btIconSource.length > 0
                source: root.btIconSource
                implicitSize: Theme.iconSize
                Layout.preferredWidth: Theme.iconSize
                Layout.preferredHeight: Theme.iconSize
                opacity: root.btEnabled ? 1.0 : 0.55
            }

            Text {
                text: root.statusLabel
                color: root.btEnabled ? Theme.textColor : Theme.mutedTextColor
                font.pixelSize: Theme.defaultFontSize
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: btMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = btBox.mapToItem(root.parentWindow.contentItem, 0, btBox.height)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: (mouse) => {
                if (mouse.button === Qt.LeftButton) {
                    Quickshell.execDetached(root.clickCommand)
                } else if (mouse.button === Qt.RightButton) {
                    root.togglePower()
                }
            }
        }
    }

    PanelWindow {
        id: btTooltipWindow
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
        implicitWidth: Math.min(320, Math.max(150, btTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, btTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: btTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Bluetooth"
                    color: Theme.textColor
                    font.pixelSize: Theme.defaultFontSize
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