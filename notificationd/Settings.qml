pragma Singleton
import QtQuick

QtObject {
    id: settings

    readonly property SystemPalette _palette: SystemPalette {
        colorGroup: SystemPalette.Active
    }

    // System palette colors
    readonly property color backgroundColor: _palette.window
    readonly property color borderColor: _palette.mid
    readonly property color criticalBorderColor: _palette.highlight

    // History & popup settings
    property int maxHistoryCount: 50
    property int defaultTimeoutMs: 5000

    // Sound theme settings (pw-play + freedesktop fallback)
    property bool soundEnabled: true
    property string soundTheme: "ocean"
    readonly property string fallbackSoundTheme: "freedesktop"
    property string soundPrefixPath: "/usr/share/sounds/"
    property string soundSubdir: "stereo"
    property string soundExtension: ".oga"
    property string defaultSoundFile: "message-new-instant" + soundExtension
    property string criticalSoundFile: "dialog-warning" + soundExtension
    property string audioPlayer: "pw-play"
}