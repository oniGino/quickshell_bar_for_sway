import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.I3

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    // Tune these if your existing spacing used different values
    property real itemSpacing: 4
    property real itemHorizontalPadding: 8

    signal interactionStarted()

    readonly property var barMonitor: {
        if (root.parentWindow && root.parentWindow.screen) {
            const m = I3.monitorFor(root.parentWindow.screen)
            if (m) return m
        }
        return I3.focusedMonitor
    }

    function isOnDifferentMonitor(ws) {
        if (!ws || !ws.monitor || !root.barMonitor) return false
        if (ws.monitor === root.barMonitor) return false
        if (ws.monitor.name && root.barMonitor.name) {
            return ws.monitor.name !== root.barMonitor.name
        }
        return true
    }

    implicitWidth: wsGroup.implicitWidth
    implicitHeight: wsGroup.implicitHeight

    Rectangle {
        id: wsGroup
        implicitWidth: wsRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.barHeight - Theme.widgetPaddingY * 2)
        radius: Theme.groupRadius
        color: Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: Theme.borderColor

        RowLayout {
            id: wsRow
            anchors.centerIn: parent
            spacing: root.itemSpacing

            Repeater {
                model: I3.workspaces

                delegate: Rectangle {
                    id: wsItem
                    required property var modelData

                    readonly property bool isOtherMonitor: root.isOnDifferentMonitor(modelData)
                    readonly property bool isActiveWs: Boolean(modelData && (modelData.focused || modelData.active))
                    readonly property bool isUrgentWs: Boolean(modelData && modelData.urgent)

                    implicitWidth: Math.max(22, wsLabel.implicitWidth + root.itemHorizontalPadding)
                    implicitHeight: Math.max(18, root.barHeight - Theme.widgetPaddingY * 2 - 4)
                    radius: Theme.pillRadius

                    color: isUrgentWs
                        ? Theme.urgentWorkspaceBackground
                        : (isActiveWs
                            ? Theme.activeWorkspaceBackground
                            : (wsMouse.containsMouse ? Theme.hoverWorkspaceBackground : Theme.workspaceItemBackground))

                    border.width: Theme.groupBorderWidth
                    border.color: isOtherMonitor ? Theme.otherMonitorBorderColor : Theme.borderColor

                    Text {
                        id: wsLabel
                        anchors.centerIn: parent
                        text: modelData.name || String(modelData.number)
                        color: isUrgentWs
                            ? Theme.urgentTextColor
                            : (isActiveWs ? Theme.highlightedTextColor : Theme.textColor)
                        font.pixelSize: Theme.workspaceFontSize
                        font.bold: isActiveWs
                    }

                    MouseArea {
                        id: wsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: {
                            root.interactionStarted()
                            if (modelData && typeof modelData.activate === "function") {
                                modelData.activate()
                            } else if (modelData) {
                                I3.dispatch("workspace number " + modelData.number)
                            }
                        }
                    }
                }
            }
        }
    }
}