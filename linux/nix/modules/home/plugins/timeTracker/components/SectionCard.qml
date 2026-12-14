import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property string title: ""
    property string detail: ""
    default property alias content: body.data

    implicitHeight: column.implicitHeight + Theme.spacingL * 2
    radius: Theme.cornerRadius
    color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.6)

    Column {
        id: column
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        spacing: Theme.spacingM

        Item {
            width: parent.width
            height: titleText.implicitHeight
            visible: root.title !== ""

            StyledText {
                id: titleText
                text: root.title
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.detail
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceVariantText
            }
        }

        Column {
            id: body
            width: parent.width
            spacing: Theme.spacingS
        }
    }
}
