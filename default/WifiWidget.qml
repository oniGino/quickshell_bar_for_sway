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

    property string iface: ""
    property string wifiState: "unknown"
    property string ssid: ""
    property string ipAddress: ""
    property real rssiDbm: Number.NaN
    property int signalPercent: -1
    property bool isConnected: false
    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    implicitWidth: wifiBox.implicitWidth
    implicitHeight: wifiBox.implicitHeight

    readonly property string compactLabel: {
        if (!isConnected) return "No Wi-Fi"
        const base = ssid.length > 0 ? ssid : "Wi-Fi"
        return signalPercent >= 0 ? (base + " " + signalPercent + "%") : base
    }

    readonly property string statusLabel: {
        if (isConnected) {
            return ssid.length > 0 ? ("Wi-Fi: " + ssid) : "Wi-Fi: Connected"
        }
        return "Wi-Fi: " + (wifiState || "Disconnected")
    }

    readonly property string tooltipDetails: {
        const lines = []
        if (iface.length > 0) lines.push("Interface: " + iface)
        lines.push("State: " + (wifiState || "unknown"))
        if (ssid.length > 0) lines.push("Network: " + ssid)
        if (signalPercent >= 0) {
            const rssiPart = !Number.isNaN(rssiDbm) ? (" (" + rssiDbm + " dBm)") : ""
            lines.push("Signal: " + signalPercent + "%" + rssiPart)
        }
        if (ipAddress.length > 0) {
            lines.push("IPv4: " + ipAddress)
        } else if (isConnected) {
            lines.push("IPv4: None assigned")
        }
        return lines.join("\n")
    }

    readonly property string wifiIconSource: {
        const candidates = []
        if (!isConnected) {
            candidates.push("network-wireless-offline", "network-wireless-disconnected", "network-wireless")
        } else if (signalPercent >= 80) {
            candidates.push("network-wireless-signal-excellent", "network-wireless")
        } else if (signalPercent >= 55) {
            candidates.push("network-wireless-signal-good", "network-wireless")
        } else if (signalPercent >= 30) {
            candidates.push("network-wireless-signal-ok", "network-wireless")
        } else if (signalPercent >= 0) {
            candidates.push("network-wireless-signal-weak", "network-wireless")
        } else {
            candidates.push("network-wireless-connected", "network-wireless")
        }

        for (let i = 0; i < candidates.length; i++) {
            const resolved = Quickshell.iconPath(candidates[i], true)
            if (resolved && resolved.length > 0) return resolved
        }
        return ""
    }

    onIfaceChanged: {
        if (iface.length > 0) {
            stationShowProc.running = false
            stationShowProc.running = true
        }
    }

    function launchImpala() {
        Quickshell.execDetached(["kitty", "impala"])
    }

    function stripAnsi(str) {
        return String(str || "").replace(/\x1b\[[0-9;]*[a-zA-Z]/g, "")
    }

    function rssiToPercent(dbm) {
        if (typeof dbm !== "number" || Number.isNaN(dbm)) return -1
        return Math.max(0, Math.min(100, Math.round((dbm + 100) * 2)))
    }

    function parseStationList(rawText) {
        const clean = stripAnsi(rawText)
        const lines = clean.split(/\r?\n/)

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!line || line.startsWith("---") || line.indexOf("Devices in Station Mode") !== -1) {
                continue
            }
            if (/^Name\s+State\b/i.test(line)) {
                continue
            }

            const parts = line.split(/\s+/)
            if (parts.length >= 2) {
                const foundIface = parts[0]
                const foundState = parts[1]
                root.wifiState = foundState
                root.isConnected = foundState.toLowerCase() === "connected"

                if (root.iface === foundIface) {
                    stationShowProc.running = false
                    stationShowProc.running = true
                } else {
                    root.iface = foundIface
                }
                return
            }
        }

        root.iface = ""
        root.wifiState = "no-station"
        root.ssid = ""
        root.ipAddress = ""
        root.rssiDbm = Number.NaN
        root.signalPercent = -1
        root.isConnected = false
    }

    function parseStationShow(rawText) {
        const clean = stripAnsi(rawText)
        const lines = clean.split(/\r?\n/)
        let foundState = root.wifiState
        let foundSsid = ""
        let foundIp = ""
        let foundRssi = Number.NaN

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!line) continue

            const match = line.match(/^(State|Connected network|IPv4 address|AverageRSSI)\s+(.+)$/)
            if (!match) continue

            const key = match[1]
            const val = match[2].trim()
            if (key === "State") {
                foundState = val
            } else if (key === "Connected network") {
                foundSsid = val
            } else if (key === "IPv4 address") {
                foundIp = val
            } else if (key === "AverageRSSI") {
                const numMatch = val.match(/-?\d+(?:\.\d+)?/)
                if (numMatch) {
                    let parsedDbm = parseFloat(numMatch[0])
                    // Some IWD builds report RSSI in hundredths of dBm (e.g. -5400)
                    if (Math.abs(parsedDbm) > 200) {
                        parsedDbm = parsedDbm / 100.0
                    }
                    foundRssi = parsedDbm
                }
            }
        }

        const lowerState = foundState.toLowerCase()
        root.wifiState = foundState || "unknown"
        root.ssid = foundSsid
        root.ipAddress = foundIp
        root.isConnected = (lowerState === "connected")
        root.rssiDbm = foundRssi
        root.signalPercent = root.isConnected ? rssiToPercent(foundRssi) : -1
    }

    Process {
        id: stationListProc
        command: ["iwctl", "station", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.parseStationList(this.text)
        }
    }

    Process {
        id: stationShowProc
        command: root.iface.length > 0 ? ["iwctl", "station", root.iface, "show"] : ["true"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.iface.length > 0) {
                    root.parseStationShow(this.text)
                }
            }
        }
    }

    Timer {
        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!stationListProc.running) {
                stationListProc.running = true
            }
        }
    }

    Rectangle {
        id: wifiBox
        implicitWidth: wifiRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: wifiMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: root.isConnected ? Theme.borderColor : Theme.mutedTextColor

        RowLayout {
            id: wifiRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.wifiIconSource.length > 0
                source: root.wifiIconSource
                implicitSize: Theme.iconSize
                Layout.preferredWidth: Theme.iconSize
                Layout.preferredHeight: Theme.iconSize
            }

            Text {
                id: wifiLabel
                text: root.compactLabel
                color: root.isConnected ? Theme.textColor : Theme.mutedTextColor
                font.pixelSize: Theme.clockFontSize
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: wifiMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = wifiBox.mapToItem(root.parentWindow.contentItem, 0, wifiBox.height)
                root.tooltipLeftMargin = Math.max(4, pos.x)
                root.isHovered = true
                if (!stationListProc.running) {
                    stationListProc.running = true
                }
            }

            onExited: {
                root.isHovered = false
            }

            onClicked: {
                root.launchImpala()
            }
        }
    }

    PanelWindow {
        id: wifiTooltipWindow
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
        implicitWidth: Math.min(300, Math.max(150, wifiTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, wifiTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: wifiTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.statusLabel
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