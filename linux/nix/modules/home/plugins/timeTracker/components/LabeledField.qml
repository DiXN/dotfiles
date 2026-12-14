import QtQuick
import qs.Common
import qs.Widgets

Column {
    id: root

    property alias label: labelText.text
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property alias leftIconName: field.leftIconName
    property string hint: ""
    property bool valid: true

    signal accepted

    spacing: Theme.spacingXS

    StyledText {
        id: labelText
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.Medium
        color: Theme.surfaceVariantText
    }

    DankTextField {
        id: field
        width: parent.width
        onAccepted: root.accepted()
    }

    StyledText {
        width: parent.width
        text: root.valid ? root.hint : "Invalid value"
        font.pixelSize: Theme.fontSizeSmall
        color: root.valid ? Theme.surfaceVariantText : Theme.error
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
    }
}
