//@ pragma RespectSystemStyle
import QtQuick
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id: bar
    anchors {
        top: !Theme.barAtBottom
        bottom: Theme.barAtBottom
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.barBackground

    RowLayout {
        anchors {
            fill: parent
            leftMargin: Theme.barHorizontalMargin
            rightMargin: Theme.barHorizontalMargin
        }
        spacing: Theme.sectionSpacing

        AppLauncherWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }
        
        WorkspacesWidget {
            barHeight: bar.implicitHeight
            onInteractionStarted: trayWidget.closeMenu()
        }

        ActiveWindowWidget {
            barHeight: bar.implicitHeight
            Layout.maximumWidth: 360
        }

        Item {
            Layout.fillWidth: true
        }
        CpuWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }
        BrightnessWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        BluetoothWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        WifiWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        PingWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        AudioWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        BatteryWidget {
            parentWindow: bar
            barHeight: bar.implicitHeight
        }

        SystemTrayWidget {
            id: trayWidget
            parentWindow: bar
        }

        ClockWidget {
            barHeight: bar.implicitHeight
        }
    }
}