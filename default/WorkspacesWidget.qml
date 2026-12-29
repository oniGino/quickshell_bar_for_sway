import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property real barHeight: Theme.barHeight

    property real itemSpacing: Theme.itemSpacing
    property real itemHorizontalPadding: Theme.itemHorizontalPadding
    readonly property string ipcCmd: "swaymsg" // change to "i3-msg" on i3

    signal interactionStarted()

    property var windowsByWorkspace: ({})
    property var hoveredWorkspace: null
    property bool isHovered: false
    property real tooltipLeftMargin: 0

    readonly property var barMonitor: {
        if (root.parentWindow && root.parentWindow.screen) {
            const m = I3.monitorFor(root.parentWindow.screen)
            if (m) return m
        }
        return I3.focusedMonitor
    }

    readonly property string hoveredWsKey: {
        if (!root.hoveredWorkspace) return ""
        return root.hoveredWorkspace.name || String(root.hoveredWorkspace.number)
    }

    readonly property var hoveredWindows: root.windowsByWorkspace[root.hoveredWsKey] || []

    function isOnDifferentMonitor(ws) {
        if (!ws || !ws.monitor || !root.barMonitor) return false
        if (ws.monitor === root.barMonitor) return false
        if (ws.monitor.name && root.barMonitor.name) {
            return ws.monitor.name !== root.barMonitor.name
        }
        return true
    }

    function collectWindows(node, outList) {
        if (!node) return

        if ((!node.nodes || node.nodes.length === 0) &&
            (!node.floating_nodes || node.floating_nodes.length === 0) &&
            node.name && node.id !== undefined) {
            outList.push({
                id: node.id,
                title: node.name,
                appId: node.app_id || (node.window_properties && node.window_properties.class) || "",
                focused: Boolean(node.focused)
            })
            return
        }

        if (node.nodes) {
            for (let i = 0; i < node.nodes.length; i++) {
                collectWindows(node.nodes[i], outList)
            }
        }
        if (node.floating_nodes) {
            for (let j = 0; j < node.floating_nodes.length; j++) {
                collectWindows(node.floating_nodes[j], outList)
            }
        }
    }

    function walkWorkspaces(node, outMap) {
        if (!node) return

        if (node.type === "workspace") {
            const list = []
            collectWindows(node, list)
            outMap[node.name] = list
            return
        }

        if (node.nodes) {
            for (let i = 0; i < node.nodes.length; i++) {
                walkWorkspaces(node.nodes[i], outMap)
            }
        }
    }

    function refreshTree() {
        if (!treeProc.running) {
            treeProc.running = true
        }
    }

    function iconForApp(appId) {
        if (!appId) return Quickshell.iconPath("application-x-executable", true)
        const entry = DesktopEntries.heuristicLookup(appId)
        const name = (entry && entry.icon) ? entry.icon : appId
        return Quickshell.iconPath(name, true)
    }

    function updateTooltipPosition(item) {
        if (!item) return
        const target = (root.parentWindow && root.parentWindow.contentItem)
            ? root.parentWindow.contentItem
            : root
        const mapped = item.mapToItem(target, 0, 0)
        root.tooltipLeftMargin = Math.max(0, Math.round(mapped.x))
    }

    Process {
        id: treeProc
        command: [root.ipcCmd, "-t", "get_tree"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text)
                    const nextMap = {}
                    root.walkWorkspaces(parsed, nextMap)
                    root.windowsByWorkspace = nextMap
                } catch (err) {
                    console.warn("Failed to parse tree:", err)
                }
            }
        }
    }

    Connections {
        target: I3
        function onRawEvent() {
            root.refreshTree()
        }
    }

    Component.onCompleted: root.refreshTree()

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

                        onEntered: {
                            root.hoveredWorkspace = modelData
                            root.updateTooltipPosition(wsItem)
                            root.isHovered = true
                        }

                        onExited: {
                            if (!wsMouse.containsMouse) {
                                root.isHovered = false
                            }
                        }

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

    PanelWindow {
        id: wsTooltipWindow
        visible: root.isHovered && root.hoveredWorkspace !== null
        screen: root.parentWindow ? root.parentWindow.screen : null
        anchors {
            top: !Theme.barAtBottom
            bottom: Theme.barAtBottom
            left: true
        }
        margins {
            top: !Theme.barAtBottom
                ? (root.parentWindow ? root.parentWindow.implicitHeight : root.barHeight)
                : 0
            bottom: Theme.barAtBottom
                ? (root.parentWindow ? root.parentWindow.implicitHeight : root.barHeight)
                : 0
            left: root.tooltipLeftMargin
        }
        implicitWidth: Math.min(340, Math.max(160, wsTooltipCol.implicitWidth + Theme.popupMarginX * 2))
        implicitHeight: Math.max(24, wsTooltipCol.implicitHeight + Theme.popupMarginY * 2)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: wsTooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: "Workspace " + root.hoveredWsKey + " (" + root.hoveredWindows.length + ")"
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipTitleFontSize
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.hoveredWindows.length === 0
                    text: "No windows"
                    color: Theme.textColor
                    opacity: 0.75
                    font.pixelSize: Theme.tooltipBodyFontSize
                }

                Repeater {
                    model: root.hoveredWindows

                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        IconImage {
                            implicitSize: 16
                            asynchronous: true
                            mipmap: true
                            source: root.iconForApp(modelData.appId)
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.maximumWidth: 290
                            text: (modelData.focused ? "• " : "")
                                + (modelData.appId ? modelData.appId + " — " : "")
                                + modelData.title
                            color: Theme.textColor
                            font.pixelSize: Theme.tooltipBodyFontSize
                            font.bold: Boolean(modelData.focused)
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}