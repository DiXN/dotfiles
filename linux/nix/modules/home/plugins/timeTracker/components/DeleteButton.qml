import QtQuick
import qs.Common
import qs.Widgets

DankActionButton {
    id: root

    property string hint: "Stop tracking and delete history"
    property bool confirming: false

    signal confirmed

    iconName: confirming ? "delete_forever" : "delete"
    iconColor: confirming ? Theme.error : Theme.surfaceVariantText
    buttonSize: 28
    tooltipText: confirming ? "Click again to confirm" : hint
    onClicked: {
        if (confirming)
            confirmed();
        confirming = !confirming;
        reset.restart();
    }

    Timer {
        id: reset
        interval: 3000
        onTriggered: root.confirming = false
    }
}
