import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris

Rectangle {
    id: mprisActiveWindowBox

    property real barHeight: Theme.barHeight

    property var player: playerPlaying()
 
    visible: playerPlaying()
    implicitWidth: Math.min(360, mprisContentRow.implicitWidth + Theme.widgetPaddingX * 2)
    implicitHeight: Math.max(22, barHeight - Theme.widgetPaddingY * 2)
    radius: Theme.groupRadius
    color: Theme.groupBoxBackground
    border.width: Theme.groupBorderWidth
    border.color: Theme.borderColor
    
    function playerPlaying() {
    for (let i = 0; i < Mpris.players.values.length; ++i) {
        const player = Mpris.players.values[i];
        if (player.playbackState === MprisPlaybackState.Playing)
            return player;
    }
    return null;
}

    RowLayout {
        id: mprisContentRow
        
        anchors {
            fill: parent
            leftMargin: Theme.widgetPaddingX
            rightMargin: Theme.widgetPaddingX
        }
        spacing: 3

        IconImage {
            source: player ? player.trackArtUrl : ""
            visible: source !== ""
            implicitSize: Theme.iconSize
            Layout.preferredWidth: Theme.iconSize
            Layout.preferredHeight: Theme.iconSize
        }

        Label {
            text: player ? player.trackTitle : "Nothing playing"
            elide: Text.ElideRight
            color: Theme.textColor
            font.pixelSize: Theme.defaultFontSize
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
        }

        Label {
            text: player ? player.trackArtist : ""
            elide: Text.ElideRight
            color: Theme.textColor
            font.pixelSize: Theme.defaultFontSize
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
        }
        RowLayout {
            spacing: 0

            ToolButton {
                icon.source: Quickshell.iconPath("media-skip-backward")
                icon.width: Theme.iconSize/2
                icon.height: Theme.iconSize/2
                padding: 1
                onClicked: if (player) player.previous()
                enabled: player !== null
            }

            ToolButton {
                icon.source: Quickshell.iconPath(
                    player && player.playbackState === MprisPlaybackState.Playing
                        ? "media-playback-pause"
                        : "media-playback-start"
                )
                icon.width: Theme.iconSize/2
                icon.height: Theme.iconSize/2
                padding: 1
                onClicked: if (player) player.playPause()
                enabled: player !== null
            }

            ToolButton {
                icon.source: Quickshell.iconPath("media-skip-forward")
                icon.width: Theme.iconSize/2
                icon.height: Theme.iconSize /2
                padding: 1
                onClicked: if (player) player.next()
                enabled: player !== null
            }
        }
    }
}
