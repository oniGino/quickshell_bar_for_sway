import QtQuick
import Quickshell
import Quickshell.Services.Notifications

QtObject {
    id: controller

    function themeSoundPath(fileName, themeName) {
        if (!fileName || fileName.length === 0) return "";
        const theme = themeName || Settings.soundTheme;
        if (!theme || theme.length === 0) return "";
        const prefix = Settings.soundPrefixPath.endsWith("/")
                     ? Settings.soundPrefixPath
                     : Settings.soundPrefixPath + "/";
        const subdir = Settings.soundSubdir ? Settings.soundSubdir + "/" : "";
        return prefix + theme + "/" + subdir + fileName;
    }

    function _playFile(filePath) {
        if (!filePath || filePath.length === 0) return false;
        Quickshell.execDetached([Settings.audioPlayer, filePath]);
        return true;
    }

    function _playThemedFile(fileName) {
        if (!fileName || fileName.length === 0) return false;

        const primaryPath = controller.themeSoundPath(fileName, Settings.soundTheme);
        const fallbackPath = controller.themeSoundPath(fileName, Settings.fallbackSoundTheme);

        if (primaryPath && fallbackPath && primaryPath !== fallbackPath) {
            Quickshell.execDetached([
                "sh",
                "-c",
                '[ -f "$1" ] && exec "$0" "$1" || exec "$0" "$2"',
                Settings.audioPlayer,
                primaryPath,
                fallbackPath
            ]);
            return true;
        }

        const target = primaryPath || fallbackPath;
        if (!target) return false;
        Quickshell.execDetached([Settings.audioPlayer, target]);
        return true;
    }

    function _normalizeSoundFileName(soundName) {
        if (!soundName || soundName.length === 0) return "";
        const hasExt = /\.[a-z0-9]+$/i.test(soundName);
        return hasExt ? soundName : soundName + Settings.soundExtension;
    }

    function playForNotification(notif) {
        if (!Settings.soundEnabled || !notif) return;

        const hints = notif.hints || {};
        if (hints["suppress-sound"] === true) {
            return;
        }

        const hintFile = hints["sound-file"] || "";
        if (hintFile.length > 0) {
            controller._playFile(hintFile);
            return;
        }

        const hintName = hints["sound-name"] || "";
        if (hintName.length > 0) {
            const fileName = controller._normalizeSoundFileName(hintName);
            if (controller._playThemedFile(fileName)) {
                return;
            }
        }

        if (notif.urgency === NotificationUrgency.Low) {
            return;
        }

        const isCritical = notif.urgency === NotificationUrgency.Critical;
        const urgencyFile = isCritical ? Settings.criticalSoundFile : Settings.defaultSoundFile;
        controller._playThemedFile(urgencyFile);
    }
}