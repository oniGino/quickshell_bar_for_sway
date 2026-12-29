import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    // --- Launcher configuration ---
    property string terminal: "kitty"

    // Supported positions:
    // "center", "top-left", "top-center", "top-right",
    // "bottom-left", "bottom-center", "bottom-right", "left", "right"
    property string menuPosition: "bottom-left"
    property int offsetX: 0
    property int offsetY: 0
    property int menuWidth: 560
    property int menuHeight: 440

    property string query: ""
    property int selectedIndex: 0

    SystemPalette {
        id: sysPalette
        colorGroup: SystemPalette.Active
    }

    function matchesQuery(entry, q) {
        const needle = q.trim().toLowerCase();
        if (needle.length === 0) return true;

        const fields = [
            entry.name || "",
            entry.genericName || "",
            entry.comment || "",
            entry.id || ""
        ];
        if (fields.some(f => f.toLowerCase().includes(needle))) {
            return true;
        }
        if (entry.keywords && entry.keywords.length) {
            return entry.keywords.some(k => String(k).toLowerCase().includes(needle));
        }
        return false;
    }

    function filteredApps() {
        const list = DesktopEntries.applications.values || [];
        return list.filter(app => matchesQuery(app, query));
    }

    function launchEntry(entry) {
        if (!entry) return;

        if (entry.runInTerminal && entry.command && entry.command.length > 0) {
            const termCmd = [root.terminal].concat(entry.command);
            if (entry.workingDirectory && entry.workingDirectory.length > 0) {
                Quickshell.execDetached({
                    command: termCmd,
                    workingDirectory: entry.workingDirectory
                });
            } else {
                Quickshell.execDetached(termCmd);
            }
        } else {
            entry.execute();
        }

        Qt.quit();
    }

    function launchSelected() {
        const apps = filteredApps();
        if (apps.length === 0) return;
        const clamped = Math.max(0, Math.min(selectedIndex, apps.length - 1));
        launchEntry(apps[clamped]);
    }

    function computedX(parentWidth, cardWidth) {
        const margin = 24;
        let baseX = Math.round((parentWidth - cardWidth) / 2);

        if (root.menuPosition.endsWith("left")) {
            baseX = margin;
        } else if (root.menuPosition.endsWith("right")) {
            baseX = parentWidth - cardWidth - margin;
        }

        return baseX + root.offsetX;
    }

    function computedY(parentHeight, cardHeight) {
        const margin = 24;
        let baseY = Math.round((parentHeight - cardHeight) / 2);

        if (root.menuPosition.startsWith("top")) {
            baseY = margin;
        } else if (root.menuPosition.startsWith("bottom")) {
            baseY = parentHeight - cardHeight - margin;
        }

        return baseY + root.offsetY;
    }

    PanelWindow {
        id: popup
        visible: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Component.onCompleted: {
            Qt.callLater(() => searchField.forceActiveFocus());
        }

        // Clicking outside the menu quits and exits Quickshell
        MouseArea {
            anchors.fill: parent
            onClicked: Qt.quit()
        }

        Rectangle {
            id: card
            width: Math.min(parent.width - 48, root.menuWidth)
            height: Math.min(parent.height - 48, root.menuHeight)
            x: root.computedX(parent.width, width)
            y: root.computedY(parent.height, height)
            radius: 14
            color: sysPalette.window
            border.color: sysPalette.mid
            border.width: 1

            // Absorb clicks inside the menu card so they don't trigger Qt.quit()
            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                TextField {
                    id: searchField
                    Layout.fillWidth: true
                    placeholderText: "Search applications..."
                    color: sysPalette.text
                    placeholderTextColor: sysPalette.placeholderText
                    selectedTextColor: sysPalette.highlightedText
                    selectionColor: sysPalette.highlight
                    font.pixelSize: 15
                    selectByMouse: true

                    background: Rectangle {
                        radius: 8
                        color: sysPalette.base
                        border.color: searchField.activeFocus ? sysPalette.highlight : sysPalette.mid
                        border.width: 1
                    }

                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                    }

                    Keys.onEscapePressed: Qt.quit()
                    Keys.onReturnPressed: root.launchSelected()
                    Keys.onEnterPressed: root.launchSelected()

                    Keys.onDownPressed: {
                        const count = root.filteredApps().length;
                        if (count > 0) {
                            root.selectedIndex = (root.selectedIndex + 1) % count;
                            resultsList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                        }
                    }

                    Keys.onUpPressed: {
                        const count = root.filteredApps().length;
                        if (count > 0) {
                            root.selectedIndex = (root.selectedIndex - 1 + count) % count;
                            resultsList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                        }
                    }
                }

                ListView {
                    id: resultsList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: root.filteredApps()

                    delegate: Rectangle {
                        id: rowItem
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex

                        width: resultsList.width
                        height: 46
                        radius: 8
                        color: isSelected ? sysPalette.highlight : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Image {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                source: rowItem.modelData.icon
                                    ? Quickshell.iconPath(rowItem.modelData.icon, "application-x-executable")
                                    : Quickshell.iconPath("application-x-executable", true)
                                fillMode: Image.PreserveAspectFit
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: rowItem.modelData.name
                                        color: rowItem.isSelected ? sysPalette.highlightedText : sysPalette.windowText
                                        font.pixelSize: 14
                                        font.bold: rowItem.isSelected
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: Boolean(rowItem.modelData.runInTerminal)
                                        text: root.terminal
                                        color: rowItem.isSelected ? sysPalette.highlightedText : sysPalette.windowText
                                        opacity: rowItem.isSelected ? 0.85 : 0.65
                                        font.pixelSize: 11
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: (rowItem.modelData.genericName || rowItem.modelData.comment || "").length > 0
                                    text: rowItem.modelData.genericName || rowItem.modelData.comment || ""
                                    color: rowItem.isSelected ? sysPalette.highlightedText : sysPalette.windowText
                                    opacity: rowItem.isSelected ? 0.85 : 0.7
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.selectedIndex = rowItem.index
                            onClicked: {
                                root.selectedIndex = rowItem.index;
                                root.launchSelected();
                            }
                        }
                    }
                }
            }
        }
    }
}