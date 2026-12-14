import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

Item {
    id: root

    property string date: ""
    property bool dateEditable: false
    property string format: "dddd, d MMM"
    property real labelWidth: 180
    property int minutes: 0
    readonly property real parsed: Utils.parseDuration(durationField.text)
    readonly property bool valid: !isNaN(parsed) && Utils.isDate(dateField.text)

    signal saved(string date, int minutes)
    signal cancelled

    function save() {
        if (valid)
            saved(dateField.text, parsed);
    }

    height: 40
    Component.onCompleted: (dateEditable ? dateField : durationField).forceActiveFocus()

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingS

        StyledText {
            visible: !root.dateEditable
            width: root.labelWidth - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: Utils.fmtDay(root.date, root.format)
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.surfaceText
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        DankTextField {
            id: dateField
            visible: root.dateEditable
            width: 170
            height: root.height
            text: root.date.slice(0, 10)
            placeholderText: "YYYY-MM-DD"
            leftIconName: "calendar_today"
            onAccepted: root.save()
        }

        DankTextField {
            id: durationField
            width: 140
            height: root.height
            text: root.minutes ? Utils.fmtMinutes(root.minutes) : ""
            placeholderText: "1h 30m"
            leftIconName: "schedule"
            onAccepted: root.save()
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: isNaN(root.parsed) ? "Use 1h 30m, 90m or 1:30" : root.parsed === 0 ? "0 removes this day" : ""
            font.pixelSize: Theme.fontSizeSmall
            color: isNaN(root.parsed) && durationField.text ? Theme.error : Theme.surfaceVariantText
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingXS

        DankActionButton {
            iconName: "check"
            iconColor: root.valid ? Theme.primary : Theme.surfaceVariantText
            enabled: root.valid
            buttonSize: 32
            tooltipText: "Save"
            onClicked: root.save()
        }

        DankActionButton {
            iconName: "close"
            buttonSize: 32
            tooltipText: "Cancel"
            onClicked: root.cancelled()
        }
    }
}
