import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Item {
    id: root
    required property PanelWindow parentWindow
    property var activeItem: null
    property var hoveredItem: null
    property real menuLeftMargin: Theme.barHorizontalMargin
    property real tooltipLeftMargin: Theme.barHorizontalMargin

    implicitWidth: trayBox.implicitWidth
    implicitHeight: trayBox.implicitHeight

    function closeMenu() {
        root.activeItem = null
    }

    function headingFor(item) {
        if (!item) return ""
        return item.tooltipTitle || item.title || item.id || ""
    }

    function bodyFor(item) {
        if (!item) return ""
        return item.tooltipDescription || ""
    }

    Rectangle {
        id: trayBox
        implicitWidth: trayRow.implicitWidth + Theme.widgetPaddingX * 2
        implicitHeight: Math.max(22, root.parentWindow ? root.parentWindow.implicitHeight - Theme.widgetPaddingY * 2 : 26)
        radius: Theme.groupRadius
        color: Theme.groupBoxBackground
        border.width: Theme.groupBorderWidth
        border.color: Theme.borderColor
        
        RowLayout {
            id: trayRow
            anchors.centerIn: parent
            spacing: Theme.traySpacing

            Repeater {
                model: SystemTray.items

                delegate: Item {
                    id: trayItem
                    required property var modelData
                    implicitWidth: 20
                    implicitHeight: 20
                    visible: Boolean(modelData)

                    function toggleMenu() {
                        if (!modelData || !modelData.hasMenu) return
                        if (root.activeItem === modelData) {
                            root.activeItem = null
                        } else {
                            const pos = trayItem.mapToItem(root.parentWindow.contentItem, 0, 0)
                            root.menuLeftMargin = Math.max(4, pos.x)
                            root.activeItem = modelData
                        }
                    }

                    Image {
                        anchors.fill: parent
                        source: trayItem.modelData ? trayItem.modelData.icon : ""
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        hoverEnabled: true

                        onEntered: {
                            if (!trayItem.modelData) return
                            const pos = trayItem.mapToItem(root.parentWindow.contentItem, 0, 0)
                            root.tooltipLeftMargin = Math.max(4, pos.x)
                            root.hoveredItem = trayItem.modelData
                        }

                        onExited: {
                            if (root.hoveredItem === trayItem.modelData) {
                                root.hoveredItem = null
                            }
                        }

                        onClicked: (mouse) => {
                            const item = trayItem.modelData
                            if (!item) return

                            if (mouse.button === Qt.LeftButton) {
                                if (item.onlyMenu && item.hasMenu) {
                                    trayItem.toggleMenu()
                                } else {
                                    root.activeItem = null
                                    item.activate()
                                }
                            } else if (mouse.button === Qt.MiddleButton) {
                                root.activeItem = null
                                item.secondaryActivate()
                            } else if (mouse.button === Qt.RightButton && item.hasMenu) {
                                trayItem.toggleMenu()
                            }
                        }

                        onWheel: (wheel) => {
                            if (trayItem.modelData) {
                                trayItem.modelData.scroll(wheel.angleDelta.y, false)
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: tooltipWindow
        readonly property string headingText: root.headingFor(root.hoveredItem)
        readonly property string bodyText: root.bodyFor(root.hoveredItem)

        visible: root.hoveredItem !== null
            && root.activeItem !== root.hoveredItem
            && (headingText.length > 0 || bodyText.length > 0)
        anchors {
            top: !Theme.barAtBottom
            bottom: Theme.barAtBottom
            left: true
        }
        margins {
            top: Theme.barAtBottom ? 0 : (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight)
            bottom: Theme.barAtBottom ? (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight) : 0        
            left: root.tooltipLeftMargin
        }
        implicitWidth: Math.min(320, Math.max(120, tooltipCard.implicitWidth))
        implicitHeight: Math.max(8, tooltipCard.implicitHeight)
        color: "transparent"

        Rectangle {
            id: tooltipCard
            anchors.fill: parent
            implicitWidth: tooltipCol.implicitWidth + Theme.popupMarginX * 2
            implicitHeight: tooltipCol.implicitHeight + Theme.popupMarginY * 2
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: tooltipCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginY
                }
                spacing: 2

                Text {
                    visible: tooltipWindow.headingText.length > 0
                    Layout.fillWidth: true
                    text: tooltipWindow.headingText
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipTitleFontSize
                    font.bold: true
                    wrapMode: Text.WordWrap
                }

                Text {
                    visible: tooltipWindow.bodyText.length > 0
                    Layout.fillWidth: true
                    text: tooltipWindow.bodyText
                    color: Theme.textColor
                    font.pixelSize: Theme.tooltipBodyFontSize
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    PanelWindow {
        id: menuWindow
        visible: root.activeItem !== null && Boolean(root.activeItem.hasMenu)
        anchors {
            top: !Theme.barAtBottom
            bottom: Theme.barAtBottom
            left: true
        }
        margins {
            top: Theme.barAtBottom ? 0 : (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight)
            bottom: Theme.barAtBottom ? (root.parentWindow ? root.parentWindow.implicitHeight : Theme.barHeight) : 0
            left: root.menuLeftMargin
        }
        implicitWidth: 224
        implicitHeight: Math.max(8, menuCard.implicitHeight)
        color: "transparent"

        QsMenuOpener {
            id: menuOpener
            menu: (root.activeItem && root.activeItem.hasMenu) ? root.activeItem.menu : null
        }

        Rectangle {
            id: menuCard
            anchors.fill: parent
            implicitHeight: menuCol.implicitHeight + Theme.popupMarginY * 2
            radius: Theme.popupRadius
            color: Theme.popupBackground
            border.width: Theme.popupBorderWidth
            border.color: Theme.borderColor

            ColumnLayout {
                id: menuCol
                anchors {
                    fill: parent
                    margins: Theme.popupMarginX
                }
                spacing: 2

                Repeater {
                    model: menuOpener.children

                    delegate: Rectangle {
                        required property var modelData
                        readonly property string entryIcon: (modelData && !modelData.isSeparator && modelData.icon) ? String(modelData.icon) : ""
                        readonly property bool hasEntryIcon: entryIcon.length > 0
                        readonly property bool isEnabled: Boolean(modelData && !modelData.isSeparator && modelData.enabled !== false)

                        Layout.fillWidth: true
                        implicitHeight: modelData && modelData.isSeparator ? 7 : 26
                        radius: Theme.menuItemRadius
                        color: modelData && modelData.isSeparator
                            ? "transparent"
                            : (entryMouse.containsMouse && isEnabled ? Theme.menuHoverBackground : "transparent")

                        Rectangle {
                            visible: Boolean(modelData && modelData.isSeparator)
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                leftMargin: 4
                                rightMargin: 4
                            }
                            height: 1
                            color: Theme.borderColor
                        }

                        RowLayout {
                        visible: Boolean(modelData && !modelData.isSeparator)
                        anchors {
                            fill: parent
                            leftMargin: 8
                            rightMargin: 8
                        }
                        spacing: 6

                        IconImage {
                            visible: hasEntryIcon
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Theme.iconSize
                            Layout.preferredHeight: Theme.iconSize
                            implicitSize: Theme.iconSize
                            source: entryIcon
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData ? (modelData.text || "") : ""
                            color: {
                                if (!isEnabled) return Theme.mutedTextColor
                                return entryMouse.containsMouse ? Theme.highlightedTextColor : Theme.textColor
                            }
                            elide: Text.ElideRight
                            font.pixelSize: Theme.menuFontSize
                        }
                    }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            enabled: isEnabled
                            hoverEnabled: true

                            onClicked: {
                                if (modelData && typeof modelData.triggered === "function") {
                                    modelData.triggered()
                                }
                                root.activeItem = null
                            }
                        }
                    }
                }
            }
        }
    }
}