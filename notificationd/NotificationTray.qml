import QtQuick
import Qt.labs.platform as Platform

Platform.SystemTrayIcon {
    id: tray

    property var historyModel
    signal openHistoryRequested()
    signal clearHistoryRequested()

    visible: true
    icon.name: "dialog-information"

    tooltip: {
        const count = tray.historyModel ? tray.historyModel.count : 0;
        if (count === 0) {
            return "Notification Server (No history yet)";
        }

        const maxLines = Math.min(count, 10);
        const lines = ["Recent Notifications (" + count + "/" + Settings.maxHistoryCount + "):"];
        for (let i = 0; i < maxLines; i++) {
            const item = tray.historyModel.get(i);
            const title = item.summary || item.body || "(No summary)";
            lines.push("• [" + item.timeStr + "] " + item.appName + ": " + title);
        }
        if (count > maxLines) {
            lines.push("… and " + (count - maxLines) + " more (left-click to view all)");
        }
        return lines.join("\n");
    }

    onActivated: (reason) => {
        if (reason === Platform.SystemTrayIcon.Trigger) {
            tray.openHistoryRequested();
        }
    }

    menu: Platform.Menu {
        Platform.MenuItem {
            text: "Clear History"
            onTriggered: tray.clearHistoryRequested()
        }
        Platform.MenuSeparator {}
        Platform.MenuItem {
            text: "Quit QSNotificationD"
            onTriggered: Qt.quit()
        }
    }
}