import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property var tracker: null

    implicitWidth: chipRow.implicitWidth + Theme.spacingM * 2
    implicitHeight: chipRow.implicitHeight + Theme.spacingXS * 2
    radius: height / 2
    color: Theme.withAlpha(tracker?.stateColor ?? Theme.surfaceVariantText, 0.15)

    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        DankIcon {
            name: root.tracker?.stateIcon ?? "timer_off"
            size: Theme.iconSizeSmall
            filled: true
            color: root.tracker?.stateColor ?? Theme.surfaceVariantText
            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            text: root.tracker?.stateLabel ?? ""
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: root.tracker?.stateColor ?? Theme.surfaceVariantText
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
