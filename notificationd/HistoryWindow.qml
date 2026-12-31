import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

FloatingWindow {
    id: win

    property var historyModel
    signal clearRequested()

    function present() {
        win.visible = true;
        historyContent.forceActiveFocus();
    }

    title: "Notification History"
    implicitWidth: 300
    implicitHeight: 520
    visible: false

    onVisibleChanged: {
        if (visible) {
            historyContent.forceActiveFocus();
        }
    }

    Rectangle {
        id: historyContent
        anchors.fill: parent
        color: Settings.backgroundColor
        focus: true

        Shortcut {
            sequence: "Escape"
            enabled: win.visible
            onActivated: win.visible = false
        }

        Keys.onEscapePressed: (event) => {
            event.accepted = true;
            win.visible = false;
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            ToolBar {
                Layout.fillWidth: true
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    Label {
                        text: "Notification History (" + (win.historyModel ? win.historyModel.count : 0) + ")"
                        font.bold: true
                        Layout.fillWidth: true
                    }

                    ToolButton {
                        icon.source: Quickshell.iconPath("trash-empty-symbolic", "trash-empty")
                        enabled: win.historyModel ? win.historyModel.count > 0 : false
                        onClicked: win.clearRequested()
                    }
                    ToolButton {
                        icon.source: Quickshell.iconPath("window-close-symbolic", "window-close")
                        onClicked: card.modelData.dismiss()
                    }
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                anchors.margins: 10
                spacing: 8
                model: win.historyModel

                delegate: Frame {
                    width: ListView.view.width
                    padding: 10

                    ColumnLayout {
                        width: parent.width
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                text: model.appName
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            Label {
                                text: model.timeStr
                                opacity: 0.7
                            }
                        }

                        IconImage {
                            visible: source !== ""
                            source: {
                                const app = model.appIcon || "";
                                if (app === "") return "";
                                return app.startsWith("/") || app.startsWith("file://")
                                       ? app
                                       : Quickshell.iconPath(app, true);
                            }
                            implicitSize: 40
                            Layout.alignment: Qt.AlignTop
                        }

                        Label {
                            visible: model.summary !== ""
                            text: model.summary
                            font.bold: true
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }

                        TextArea {
                            text: model.body || ""
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            textFormat: Text.RichText
                            background: null
                            Layout.fillWidth: true
                        }

                        Image {
                            visible: source !== "" 
                            source: model.image || ""
                            fillMode: Image.PreserveAspectFit
                            Layout.alignment: Qt.AlignBottom
                        }

                        Label { 
                            visible: model.actionsSummary !== ""
                            text: "Actions: " + model.actionsSummary
                            opacity: 0.75
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: win.historyModel ? win.historyModel.count === 0 : true
                    text: "No notifications received yet."
                    opacity: 0.65
                }
            }
        }
    }
}