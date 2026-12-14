import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property string value: ""
    property string label: ""
    property string icon: ""
    property string detail: ""

    implicitHeight: tileCol.implicitHeight + Theme.spacingM * 2
    radius: Theme.cornerRadius
    color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.6)

    Column {
        id: tileCol
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingXS

        Row {
            width: parent.width
            spacing: Theme.spacingXS

            DankIcon {
                name: root.icon
                size: Theme.iconSizeSmall
                color: Theme.primary
                visible: root.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                width: parent.width - (root.icon ? Theme.iconSizeSmall + parent.spacing : 0)
                text: root.label
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        StyledText {
            width: parent.width
            text: root.value
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            font.pixelSize: Theme.fontSizeXLarge
            font.weight: Font.Bold
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            visible: root.detail !== ""
            text: root.detail
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }
    }
}
