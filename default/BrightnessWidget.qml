import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    property var outputs: []
    property int selectedIndex: 0
    property int brightnessPercent: -1
    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property string selectedOutput: {
        if (!outputs || outputs.length === 0) return ""
        const idx = Math.max(0, Math.min(outputs.length - 1, selectedIndex))
        return String(outputs[idx])
    }

    readonly property bool isKeyboardOutput: {
        return selectedOutput.toLowerCase().indexOf("kbd") !== -1
    }

    readonly property string brightnessIconSource: {
        const names = isKeyboardOutput
            ? ["input-keyboard-symbolic", "keyboard-brightness-symbolic", "input-keyboard"]
            : (brightnessPercent >= 66
                ? ["display-brightness-high-symbolic", "display-brightness-symbolic", "video-display-symbolic"]
                : (brightnessPercent >= 33
                    ? ["display-brightness-medium-symbolic", "display-brightness-symbolic", "video-display-symbolic"]
                    : ["display-brightness-low-symbolic", "display-brightness-symbolic", "video-display-symbolic"]))

        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    readonly property string compactLabel: {
        return brightnessPercent >= 0 ? (brightnessPercent + "%") : "--%"
    }

    readonly property string tooltipDetails: {
        const lines = []
        if (outputs.length > 0) {
            lines.push("Outputs (" + outputs.length + "):")
            for (let i = 0; i < outputs.length; i++) {
                const marker = (i === selectedIndex) ? "▸ " : "  "
                lines.push(marker + outputs[i])
            }
        } else {
            lines.push("Outputs: None listed")
        }
        lines.push("Brightness: " + (brightnessPercent >= 0 ? (brightnessPercent + "%") : "Unavailable"))
        if (outputs.length > 1) {
            lines.push("Right-click: Cycle output")
        }
        lines.push("Scroll: Adjust ±5%")
        return lines.join("\n")
    }

    implicitWidth: brightBox.implicitWidth
    implicitHeight: brightBox.implicitHeight

    function cycleOutput() {
        if (!outputs || outputs.length <= 1) return
        selectedIndex = (selectedIndex + 1) % outputs.length
        refreshBrightness()
    }

    function refreshBrightness() {
        if (!readListProc.running) {
            readListProc.running = true
        }
        if (!readBrightnessProc.running) {
            readBrightnessProc.running = true
        }
    }

    function adjustBrightness(deltaY) {
        if (adjustProc.running) return
        const stepArg = deltaY > 0 ? "+5%" : "5%-"
        if (selectedOutput.length > 0) {
            adjustProc.command = ["xbacklight", "-ctrl", selectedOutput, "-set", stepArg]
        } else {
            adjustProc.command = ["xbacklight", "-set", stepArg]
        }
        adjustProc.running = true
    }

    function parseOutputList(rawText) {
        const lines = String(rawText || "")
            .split(/\r?\n/)
            .map((l) => l.trim())
            .filter((l) => l.length > 0)

        root.outputs = lines
        if (root.selectedIndex >= root.outputs.length) {
            root.selectedIndex = 0
        }
    }

    function parseBrightnessValue(rawText) {
        const match = String(rawText || "").trim().match(/-?\d+(?:\.\d+)?/)
        if (!match) {
            root.brightnessPercent = -1
            return
        }
        const val = Math.round(parseFloat(match[0]))
        root.brightnessPercent = Math.max(0, Math.min(100, val))
    }

    Process {
        id: udevMonitorProc
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser {
            onRead: (line) => {
                const trimmed = String(line || "").trim()
                if (trimmed.indexOf("UDEV") !== -1 || trimmed.indexOf("/backlight/") !== -1) {
                    root.refreshBrightness()
                }
            }
        }
    }

    Process {
        id: readListProc
        running: true
        command: ["xbacklight", "-list"]
        stdout: StdioCollector {
            onStreamFinished: root.parseOutputList(this.text)
        }
    }

    Process {
        id: readBrightnessProc
        running: true
        command: root.selectedOutput.length > 0
            ? ["xbacklight", "-ctrl", root.selectedOutput, "-get"]
            : ["xbacklight", "-get"]
        stdout: StdioCollector {
            onStreamFinished: root.parseBrightnessValue(this.text)
        }
    }

    Process {
        id: adjustProc
        stdout: StdioCollector {
            onStreamFinished: root.refreshBrightness()
        }
    }

    Rectangle {
        id: brightBox
        implicitWidth: brightRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: brightMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: Theme.borderColor

        RowLayout {
            id: brightRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.brightnessIconSource.length > 0
                source: root.brightnessIconSource
                implicitSize: Theme.iconSize
                Layout.preferredWidth: Theme.iconSize
                Layout.preferredHeight: Theme.iconSize
            }

            Text {
                text: root.compactLabel
                color: Theme.textColor
                font.pixelSize: Theme.clockFontSize
            }
        }

        MouseArea {
            id: brightMouse
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            hoverEnabled: true

            onEntered: {
                const pos = brightBox.mapToItem(root.parentWindow.contentItem, 0, brightBox.height)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
                root.refreshBrightness()
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    root.cycleOutput()
                }
            }

            onWheel: (wheel) => {
                root.adjustBrightness(wheel.angleDelta.y)
            }
        }
    }

    PanelWindow {
        id: brightTooltipWindow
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
        implicitWidth: Math.min(320, Math.max(160, brightTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, brightTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: brightTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Display & Backlight"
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