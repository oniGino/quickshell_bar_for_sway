//@ pragma RespectSystemStyle
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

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
                spacing: Theme.widgetSpacing

                AppLauncherWidget {
                    parentWindow: bar
                    barHeight: bar.implicitHeight
                }

                WorkspacesWidget {
                    barHeight: bar.implicitHeight
                    onInteractionStarted: trayWidget.closeMenu()
                    parentWindow: bar
                }
                
                // MprisWidget {
                //     barHeight: bar.implicitHeight
                //     Layout.maximumWidth: 180
                // }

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
    }
}