import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

Item {
    id: root

    property string date: ""
    property string format: "ddd, d MMM"
    property int duration: 0
    property int max: 1
    property color barColor: Theme.primary
    property string note: ""
    property real labelWidth: 150

    height: 28

    StyledText {
        id: label
        width: root.labelWidth
        anchors.verticalCenter: parent.verticalCenter
        text: Utils.fmtDay(root.date, root.format)
        font.pixelSize: Theme.fontSizeMedium
        color: Theme.surfaceText
        elide: Text.ElideRight
    }

    ShareBar {
        anchors.left: label.right
        anchors.right: noteRow.left
        anchors.rightMargin: Theme.spacingM
        anchors.verticalCenter: parent.verticalCenter
        value: root.duration / Math.max(1, root.max)
        barColor: root.barColor
    }

    Row {
        id: noteRow
        anchors.right: durationText.left
        anchors.rightMargin: root.note ? Theme.spacingM : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingXS
        visible: root.note !== ""
        width: visible ? implicitWidth : 0

        DankIcon {
            name: "bookmark"
            size: Theme.iconSizeSmall
            color: root.barColor
            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            text: root.note
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    StyledText {
        id: durationText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 64
        horizontalAlignment: Text.AlignRight
        text: Utils.fmtMinutes(root.duration)
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }
}
