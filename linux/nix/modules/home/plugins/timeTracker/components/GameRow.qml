import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

Item {
    id: root

    property var tracker: null
    property var stat: null
    property bool deletable: false
    property bool expandable: false
    property bool expanded: false

    signal toggled
    property real share: tracker?.maxWeek ? (stat?.week_duration ?? 0) / tracker.maxWeek : tracker?.maxTotal ? (stat?.total_duration ?? 0) / tracker.maxTotal : 0

    implicitHeight: 60

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expandable ? root.toggled() : root.tracker?.openApp(root.stat.app.id)
    }

    PosterImage {
        id: thumb
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height - Theme.spacingXS
        width: height * 0.75
        path: root.tracker?.posterFor(root.stat?.app) ?? ""
    }

    Column {
        anchors.left: thumb.right
        anchors.right: actions.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingS
        spacing: 2

        StyledText {
            width: parent.width
            text: Utils.displayName(root.stat?.app)
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: deleteButton.confirming ? "Click again to delete all history" : `Today ${Utils.fmtMinutes(root.stat?.today_duration)} · Week ${Utils.fmtMinutes(root.stat?.week_duration)} · ${Utils.fmtMinutes(root.stat?.total_duration)} total`
            font.pixelSize: Theme.fontSizeSmall
            color: deleteButton.confirming ? Theme.error : Theme.surfaceVariantText
            elide: Text.ElideRight
        }

        ShareBar {
            width: parent.width
            value: root.share
        }
    }

    Row {
        id: actions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingXS

        StyledText {
            text: `${root.stat?.app.launches ?? 0}×`
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            anchors.verticalCenter: parent.verticalCenter
        }

        DankIcon {
            visible: root.expandable
            name: root.expanded ? "expand_less" : "expand_more"
            size: Theme.iconSize
            color: Theme.surfaceVariantText
            anchors.verticalCenter: parent.verticalCenter
        }

        DankActionButton {
            visible: root.expandable
            iconName: "open_in_new"
            buttonSize: 28
            tooltipText: "Open game"
            anchors.verticalCenter: parent.verticalCenter
            onClicked: root.tracker.openApp(root.stat.app.id)
        }

        DeleteButton {
            id: deleteButton
            visible: root.deletable
            onConfirmed: root.tracker.deleteProcess(root.stat.app.name)
        }
    }
}
