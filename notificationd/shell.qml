//@ pragma ShellId qs-notificationd

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

ShellRoot {
    id: root

    property var historyModel: ListModel {}

    function appendHistory(notif) {
        const actionNames = [];
        if (notif.actions) {
            for (let i = 0; i < notif.actions.length; i++) {
                actionNames.push(notif.actions[i].text || notif.actions[i].identifier);
            }
        }
        historyModel.insert(0, {
            timeStr: Qt.formatTime(new Date(), "h:mm:ss AP"),
            appName: notif.appName || "Application",
            summary: notif.summary || "",
            body: notif.body || "",
            appIcon: notif.appIcon || "",
            image: notif.image || "",
            actionsSummary: actionNames.join(" • ")
        });

        while (historyModel.count > Settings.maxHistoryCount) {
            historyModel.remove(historyModel.count - 1);
        }
    }

    function openHistory() {
        historyWindow.present();
    }

    function toggleHistory() {
        if (historyWindow.visible) {
            historyWindow.visible = false;
        } else {
            root.openHistory();
        }
    }

    function focusSourceWindow(notif) {
        if (!notif) return false;

        const candidates = [
            (notif.desktopEntry || "").toLowerCase(),
            (notif.appName || "").toLowerCase()
        ].filter((s) => s.length > 0);

        if (candidates.length === 0) return false;

        const list = ToplevelManager.toplevels ? ToplevelManager.toplevels.values : [];
        for (let i = 0; i < list.length; i++) {
            const win = list[i];
            const appId = (win.appId || "").toLowerCase();
            const title = (win.title || "").toLowerCase();

            for (let j = 0; j < candidates.length; j++) {
                const needle = candidates[j];
                if ((appId && (appId === needle || appId.includes(needle) || needle.includes(appId))) ||
                    (title && title.includes(needle))) {
                    if (typeof win.activate === "function") {
                        win.activate();
                        return true;
                    }
                }
            }
        }
        return false;
    }

    SoundController {
        id: soundController
    }

    NotificationServer {
        id: notifServer

        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true
        persistenceSupported: true

        onNotification: (notif) => {
            notif.tracked = true;
            root.appendHistory(notif);
            soundController.playForNotification(notif);
        }
    }

    NotificationTray {
        id: trayIcon
        historyModel: root.historyModel
        onOpenHistoryRequested: root.openHistory()
        onClearHistoryRequested: root.historyModel.clear()
    }

    PopupOverlay {
        id: popupWindow
        notifications: notifServer.trackedNotifications.values
        onActivateSource: (notif) => root.focusSourceWindow(notif)
    }

    HistoryWindow {
        id: historyWindow
        historyModel: root.historyModel
        onClearRequested: root.historyModel.clear()
    }
}