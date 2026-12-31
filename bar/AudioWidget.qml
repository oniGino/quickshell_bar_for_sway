import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    property var clickCommand: ["kitty", "wiremix"]

    property bool isHovered: false
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property var sourceAudio: source ? source.audio : null

    readonly property bool sinkMuted: Boolean(sinkAudio && sinkAudio.muted)
    readonly property bool micMuted: Boolean(sourceAudio && sourceAudio.muted)

    readonly property int volumePercent: {
        if (!sinkAudio || typeof sinkAudio.volume !== "number") return 0
        return Math.max(0, Math.round(sinkAudio.volume * 100))
    }

    readonly property string compactLabel: {
        const volPart = sinkMuted ? "Muted" : (volumePercent + "%")
        const micPart = sourceAudio ? (micMuted ? " | Mic Muted" : " | Mic On") : ""
        return volPart + micPart
    }

    readonly property string audioIconSource: {
        const names = sinkMuted
            ? ["audio-volume-muted-symbolic", "audio-volume-muted"]
            : (volumePercent >= 66
                ? ["audio-volume-high-symbolic", "audio-volume-high"]
                : (volumePercent >= 33
                    ? ["audio-volume-medium-symbolic", "audio-volume-medium"]
                    : ["audio-volume-low-symbolic", "audio-volume-low"]))

        for (let i = 0; i < names.length; i++) {
            const p = Quickshell.iconPath(names[i], true)
            if (p && p.length > 0) return p
        }
        return ""
    }

    readonly property string tooltipDetails: {
        const lines = []
        lines.push("PipeWire: " + (Pipewire.ready ? "Ready" : "Syncing..."))
        if (sink) {
            const sinkName = sink.description || sink.name || "Default Sink"
            lines.push("Output: " + sinkName + (sinkMuted ? " (Muted)" : (" — " + volumePercent + "%")))
        } else {
            lines.push("Output: None")
        }
        if (source) {
            const srcName = source.description || source.name || "Default Source"
            lines.push("Input: " + srcName + (micMuted ? " (Muted)" : " (Active)"))
        } else {
            lines.push("Input: None")
        }
        return lines.join("\n")
    }

    PwObjectTracker {
        objects: [root.sink, root.source].filter((o) => Boolean(o))
    }

    implicitWidth: audioBox.implicitWidth
    implicitHeight: audioBox.implicitHeight

    function toggleSinkMute() {
        if (root.sinkAudio) {
            root.sinkAudio.muted = !root.sinkAudio.muted
        }
    }

    function toggleMicMute() {
        if (root.sourceAudio) {
            root.sourceAudio.muted = !root.sourceAudio.muted
        }
    }

    function adjustVolume(deltaY) {
        if (!root.sinkAudio) return
        const step = 0.05
        const current = typeof root.sinkAudio.volume === "number" ? root.sinkAudio.volume : 0
        const next = deltaY > 0 ? Math.min(1.5, current + step) : Math.max(0.0, current - step)
        root.sinkAudio.volume = Math.round(next * 100) / 100
        if (deltaY > 0 && root.sinkAudio.muted) {
            root.sinkAudio.muted = false
        }
    }

    Rectangle {
        id: audioBox
        implicitWidth: audioRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: audioMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: (root.sinkMuted || root.micMuted) ? Theme.mutedTextColor : Theme.borderColor

        RowLayout {
            id: audioRow
            anchors.centerIn: parent
            spacing: 6

            IconImage {
                visible: root.audioIconSource.length > 0
                source: root.audioIconSource
                implicitSize: Theme.iconSize
                width: Theme.iconSize
                height: Theme.iconSize
            }

            Text {
                text: root.compactLabel
                color: root.sinkMuted ? Theme.mutedTextColor : Theme.textColor
                font.pixelSize: Theme.defaultFontSize
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: audioMouse
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                const pos = audioBox.mapToItem(root.parentWindow.contentItem, 0, audioBox.height)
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
                    root.toggleSinkMute()
                    //root.toggleMicMute()
                }
            }

            onWheel: (wheel) => {
                root.adjustVolume(wheel.angleDelta.y)
            }
        }
    }

    PanelWindow {
        id: audioTooltipWindow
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
        implicitWidth: Math.min(340, Math.max(160, audioTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(8, audioTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: audioTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "PipeWire Audio"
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