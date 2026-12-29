import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight
    property int pollIntervalMs: 2000

    property int cpuPercent: -1
    property real freqGhz: -1.0
    property int coreCount: 0
    property real tempFahrenheit: -999.0
    property string tempSourceLabel: ""
    property real prevTotal: -1
    property real prevIdle: -1
    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property string cpuIconSource: {
        const names = ["cpu-symbolic", "preferences-system-monitor-symbolic", "utilities-system-monitor-symbolic"]
        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    readonly property bool hasTemp: tempFahrenheit > -900.0

    readonly property string compactLabel: {
        const parts = []
        parts.push(cpuPercent >= 0 ? (cpuPercent + "%") : "--%")
        if (freqGhz >= 0) parts.push(freqGhz.toFixed(2) + " GHz")
        if (hasTemp) parts.push(Math.round(tempFahrenheit) + "°F")
        return parts.join(" · ")
    }

    readonly property string tooltipDetails: {
        const lines = []
        lines.push("CPU Usage (All Cores): " + (cpuPercent >= 0 ? (cpuPercent + "%") : "Sampling..."))
        if (freqGhz >= 0) {
            const coreNote = coreCount > 0 ? (" across " + coreCount + " cores") : " (all cores)"
            lines.push("Avg Frequency: " + freqGhz.toFixed(2) + " GHz" + coreNote)
        } else {
            lines.push("Avg Frequency: Unavailable")
        }
        lines.push("Temperature: " + (hasTemp ? (tempFahrenheit.toFixed(1) + "°F") : "Unavailable"))
        if (tempSourceLabel.length > 0) lines.push("Sensor: " + tempSourceLabel)
        lines.push("Interval: " + (pollIntervalMs / 1000) + "s")
        lines.push("Click: Open btop")
        return lines.join("\n")
    }

    implicitWidth: cpuBox.implicitWidth
    implicitHeight: cpuBox.implicitHeight

    function cToF(celsius) {
        return (celsius * 9.0) / 5.0 + 32.0
    }

    function parseProcStat(rawText) {
        const firstLine = String(rawText || "").trim().split(/\r?\n/)[0] || ""
        const parts = firstLine.trim().split(/\s+/)
        if (parts.length < 5 || parts[0] !== "cpu") return

        const nums = []
        for (let i = 1; i < parts.length; i++) {
            nums.push(parseFloat(parts[i]) || 0)
        }

        const idle = nums[3] + (nums[4] || 0)
        let total = 0
        for (let i = 0; i < nums.length; i++) {
            total += nums[i]
        }

        if (root.prevTotal >= 0 && total > root.prevTotal) {
            const deltaTotal = total - root.prevTotal
            const deltaIdle = idle - root.prevIdle
            root.cpuPercent = Math.max(0, Math.min(100, Math.round(((deltaTotal - deltaIdle) / deltaTotal) * 100)))
        }

        root.prevTotal = total
        root.prevIdle = idle
    }

    // Output format: "<avg_khz>|<core_count>|<sensor_label>|<millidegrees_c>"
    function parseTelemetry(rawText) {
        const line = String(rawText || "").trim().split(/\r?\n/).pop() || ""
        const parts = line.split("|")

        const khz = parseFloat(parts[0])
        const cores = parseInt(parts[1], 10)
        root.coreCount = (!Number.isNaN(cores) && cores > 0) ? cores : 0

        if (!Number.isNaN(khz) && khz > 0) {
            root.freqGhz = khz / 1000000.0
        } else {
            root.freqGhz = -1.0
        }

        root.tempSourceLabel = (parts[2] || "").trim()
        const milliC = parseFloat(parts[3])
        if (!Number.isNaN(milliC) && milliC > -100000) {
            root.tempFahrenheit = root.cToF(milliC / 1000.0)
        } else {
            root.tempFahrenheit = -999.0
        }
    }

    Process {
        id: cpuStatProc
        command: ["head", "-n", "1", "/proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: root.parseProcStat(this.text)
        }
    }

    Process {
        id: telemetryProc
        command: [
            "sh", "-c",
            "sum=0; cnt=0; " +
            "for f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq; do " +
            "  [ -r \"$f\" ] || continue; " +
            "  v=$(cat \"$f\" 2>/dev/null); " +
            "  case \"$v\" in ''|*[!0-9]*) continue ;; esac; " +
            "  sum=$((sum + v)); cnt=$((cnt + 1)); " +
            "done; " +
            "if [ \"$cnt\" -gt 0 ]; then " +
            "  avg_khz=$(awk -v s=\"$sum\" -v c=\"$cnt\" 'BEGIN { printf \"%.0f\", s / c }'); " +
            "else " +
            "  awk_out=$(awk '/^cpu MHz/{sum+=$4; cnt++} END{if(cnt>0) printf \"%.0f|%d\\n\", (sum/cnt)*1000, cnt; else print \"|0\"}' /proc/cpuinfo); " +
            "  avg_khz=${awk_out%%|*}; cnt=${awk_out##*|}; " +
            "fi; " +
            "t_label=''; t_val=''; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  [ -r \"$h/name\" ] || continue; " +
            "  n=$(cat \"$h/name\" 2>/dev/null); " +
            "  case \"$n\" in coretemp|k10temp|zenpower|cpu_thermal) " +
            "    if [ -r \"$h/temp1_input\" ]; then t_label=\"$n\"; t_val=$(cat \"$h/temp1_input\" 2>/dev/null); break; fi ;; " +
            "  esac; " +
            "done; " +
            "if [ -z \"$t_val\" ] && [ -r /sys/class/thermal/thermal_zone0/temp ]; then " +
            "  t_label=$(cat /sys/class/thermal/thermal_zone0/type 2>/dev/null || echo thermal_zone0); " +
            "  t_val=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null); " +
            "fi; " +
            "printf '%s|%s|%s|%s\\n' \"$avg_khz\" \"$cnt\" \"$t_label\" \"$t_val\""
        ]
        stdout: StdioCollector {
            onStreamFinished: root.parseTelemetry(this.text)
        }
    }

    Timer {
        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!cpuStatProc.running) {
                cpuStatProc.running = true
            }
            if (!telemetryProc.running) {
                telemetryProc.running = true
            }
        }
    }

    Rectangle {
        id: cpuBox
        implicitWidth: cpuRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: cpuMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: Theme.borderColor

        RowLayout {
            id: cpuRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.cpuIconSource.length > 0
                source: root.cpuIconSource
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
            id: cpuMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = cpuBox.mapToItem(root.parentWindow.contentItem, 0, 0)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: {
                Quickshell.execDetached(["kitty", "btop"])
            }
        }
    }

    PanelWindow {
        id: cpuTooltipWindow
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
        implicitWidth: Math.min(340, Math.max(160, cpuTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, cpuTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: cpuTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Processor"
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