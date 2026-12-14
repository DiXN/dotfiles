import QtQuick
import qs.Common

Rectangle {
    property real value: 0
    property color barColor: Theme.primary

    height: 4
    radius: 2
    color: Theme.surfaceContainerHighest

    Rectangle {
        width: parent.width * Math.min(1, Math.max(0, parent.value))
        height: parent.height
        radius: 2
        color: parent.barColor
    }
}
