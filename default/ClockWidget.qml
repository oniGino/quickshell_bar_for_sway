import QtQuick
import Quickshell

Rectangle {
    id: clockBox
    property real barHeight: Theme.barHeight

    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    implicitWidth: clockText.implicitWidth + Theme.widgetPaddingX * 2
    implicitHeight: Math.max(22, barHeight - Theme.widgetPaddingY * 2)
    radius: Theme.groupRadius
    color: Theme.groupBoxBackground
    border.width: Theme.groupBorderWidth
    border.color: Theme.borderColor

    Text {
        id: clockText
        anchors.centerIn: parent
        text: Qt.formatDateTime(systemClock.date, "ddd, dd MMM, hh:mm AP")
        color: Theme.textColor
        font.pixelSize: Theme.clockFontSize
    }
}