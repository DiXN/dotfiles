import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

Item {
    id: root

    property var points: []
    property bool showValues: points.length <= 7
    property int labelEvery: 1
    readonly property real maxValue: Math.max(1, ...points.map(p => p.value))
    readonly property real slot: points.length ? width / points.length : 0

    implicitHeight: 180

    Repeater {
        model: root.points

        delegate: Item {
            required property var modelData
            required property int index

            x: index * root.slot
            width: root.slot
            height: root.height

            StyledText {
                id: label
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                text: index % root.labelEvery === 0 ? modelData.label : ""
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            Rectangle {
                id: bar
                anchors.bottom: label.top
                anchors.bottomMargin: Theme.spacingXS
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(2, root.slot * 0.6)
                height: Math.max(modelData.value > 0 ? 3 : 0, (root.height - label.height - valueText.height - Theme.spacingXS * 2) * modelData.value / root.maxValue)
                radius: Math.min(width / 2, Theme.cornerRadius / 2)
                color: hover.containsMouse ? Theme.primary : Theme.withAlpha(Theme.primary, 0.7)
            }

            StyledText {
                id: valueText
                anchors.bottom: bar.top
                anchors.bottomMargin: Theme.spacingXS
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.showValues || hover.containsMouse
                text: Utils.fmtMinutes(modelData.value)
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
            }
        }
    }
}
