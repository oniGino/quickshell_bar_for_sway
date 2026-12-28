import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

Rectangle {
    id: activeWindowBox
    property real barHeight: Theme.barHeight
    property string fallbackIcon: "application-x-executable"

    readonly property var activeToplevel: ToplevelManager.activeToplevel
    readonly property string windowTitle: {
        if (!activeToplevel) return ""
        return activeToplevel.title || activeToplevel.appId || ""
    }

    function normalizeKey(value) {
        return String(value || "").toLowerCase().replace(/[^a-z0-9]/g, "")
    }

    function findDesktopEntry(appId, title) {
        if (!appId && !title) return null

        // 1. Exact ID lookup (also checks hidden/NoDisplay entries)
        if (appId) {
            const exact = DesktopEntries.byId(appId)
            if (exact && exact.icon) return exact
        }

        // 2. Built-in heuristic lookup on appId
        if (appId) {
            const heuristic = DesktopEntries.heuristicLookup(appId)
            if (heuristic && heuristic.icon) return heuristic
        }

        // 3. Scan installed applications by normalized id, name, or exec command
        const apps = DesktopEntries.applications && DesktopEntries.applications.values
            ? DesktopEntries.applications.values
            : []
        const normId = normalizeKey(appId)
        const normTitle = normalizeKey(title)

        for (let i = 0; i < apps.length; i++) {
            const entry = apps[i]
            if (!entry || !entry.icon) continue

            const entryIdNorm = normalizeKey(entry.id)
            const entryNameNorm = normalizeKey(entry.name)
            const execStr = String(entry.execString || "").toLowerCase()

            if (normId && (entryIdNorm === normId || entryNameNorm === normId || entryIdNorm.endsWith(normId))) {
                return entry
            }

            if (appId && execStr.indexOf(String(appId).toLowerCase()) !== -1) {
                return entry
            }
        }

        // 4. Last-resort heuristic lookup on title
        if (title) {
            const titleMatch = DesktopEntries.heuristicLookup(title)
            if (titleMatch && titleMatch.icon) return titleMatch
        }

        return null
    }

    readonly property string resolvedIcon: {
        if (!activeToplevel) return ""
        const entry = findDesktopEntry(activeToplevel.appId || "", activeToplevel.title || "")
        if (entry && entry.icon) {
            const resolved = Quickshell.iconPath(String(entry.icon), true)
            return resolved || String(entry.icon)
        }
        if (activeToplevel.appId) {
            const directPath = Quickshell.iconPath(String(activeToplevel.appId), true)
            if (directPath) return directPath
        }
        return fallbackIcon
    }

    visible: windowTitle.length > 0
    implicitWidth: Math.min(360, contentRow.implicitWidth + Theme.widgetPaddingX * 2)
    implicitHeight: Math.max(22, barHeight - Theme.widgetPaddingY * 2)
    radius: Theme.groupRadius
    color: Theme.groupBoxBackground
    border.width: Theme.groupBorderWidth
    border.color: Theme.borderColor

    RowLayout {
        id: contentRow
        anchors {
            fill: parent
            leftMargin: Theme.widgetPaddingX
            rightMargin: Theme.widgetPaddingX
        }
        spacing: 6

        IconImage {
            visible: activeWindowBox.resolvedIcon.length > 0
            source: activeWindowBox.resolvedIcon
            implicitSize: Theme.iconSize
            Layout.preferredWidth: Theme.iconSize
            Layout.preferredHeight: Theme.iconSize
        }

        Text {
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
            text: activeWindowBox.windowTitle
            color: Theme.textColor
            font.pixelSize: Theme.activeWindowFontSize
            elide: Text.ElideRight
        }
    }
}