import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import Quickshell.Wayland

PanelWindow {
    id: popup

    property var notifications: []
    signal activateSource(var notif)

    anchors {
        bottom: true
        right: true
    }
    margins {
        bottom: 16
        right: 16
    }
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 380
    implicitHeight: Math.max(1, notifList.implicitHeight)
    visible: popup.notifications && popup.notifications.length > 0

    color: "transparent"

    ColumnLayout {
        id: notifList
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 380
        spacing: 8

        Repeater {
            model: popup.notifications

            delegate: Rectangle {
                id: card
                required property var modelData
                width: notifList.width
                implicitHeight: cardContent.implicitHeight + 24
                radius: 8
                color: Settings.backgroundColor
                border.width: 1
                border.color: card.modelData.urgency === NotificationUrgency.Critical
                              ? Settings.criticalBorderColor
                              : Settings.borderColor

                MouseArea {
                    anchors.fill: parent
                    z: 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        popup.activateSource(card.modelData);
                        if (!card.modelData.resident) {
                            card.modelData.dismiss();
                        }
                    }
                }

                Timer {
                    id: expireTimer
                    running: !hoverHandler.hovered
                    repeat: false
                    interval: card.modelData.expireTimeout > 0
                              ? card.modelData.expireTimeout * 1000
                              : Settings.defaultTimeoutMs
                    onTriggered: {
                        if (card.modelData) {
                            card.modelData.expire();
                        }
                    }
                }

                HoverHandler {
                    id: hoverHandler
                }

                ColumnLayout {
                    id: cardContent
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8
                    z: 1

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        IconImage {
                            visible: source !== ""
                            source: {
                                const img = card.modelData.image || "";
                                const app = card.modelData.appIcon || "";
                                if (img !== "" && app === "") return img;
                                if (app === "") return "";
                                return app.startsWith("/") || app.startsWith("file://")
                                       ? app
                                       : Quickshell.iconPath(app, true);
                            }
                            implicitSize: 40
                            Layout.alignment: Qt.AlignTop
                            MouseArea {
                                // anchors.fill: parent
                                // z: 0
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    popup.activateSource(card.modelData);
                                    if (!card.modelData.resident) {
                                        card.modelData.dismiss();
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: card.modelData.summary || card.modelData.appName || "Notification"
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                ToolButton {
                                    icon.source: Quickshell.iconPath("window-close-symbolic", "window-close")
                                    onClicked: card.modelData.dismiss()
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Image {
                                    visible: source !== "" && source != "image://icon/" + card.modelData.appIcon && card.modelData.appIcon != ""
                                    source: card.modelData.image
                                    Layout.maximumWidth: 200
                                    Layout.maximumHeight: 200
                                    // Layout.preferredWidth: 200
                                    // Layout.preferredHeight: 200
                                    fillMode: Image.PreserveAspectFit
                                    Layout.alignment: Qt.AlignBottom
                                }

                                Label {
                                    visible: card.modelData.body !== ""
                                    text: card.modelData.body
                                    textFormat: Text.RichText
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                }
                            }
                            
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: card.modelData.actions && card.modelData.actions.length > 0

                        Repeater {
                            model: card.modelData.actions

                            delegate: Button {
                                required property var modelData
                                text: modelData.text || modelData.identifier
                                onClicked: {
                                    popup.activateSource(card.modelData);
                                    modelData.invoke();
                                    if (!card.modelData.resident) {
                                        card.modelData.dismiss();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}