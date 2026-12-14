import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

StyledRect {
    id: root

    property var tracker: null
    readonly property var stat: tracker?.heroStat ?? null
    readonly property string poster: tracker?.posterFor(stat?.app) ?? ""
    readonly property bool live: tracker?.tracking ?? false

    property bool showBackdrop: true

    implicitHeight: Math.max(150, info.implicitHeight + Theme.spacingM * 2)
    radius: Theme.cornerRadius
    color: showBackdrop ? Theme.surfaceContainerHigh : "transparent"
    clip: true

    PosterBackdrop {
        anchors.fill: parent
        path: root.showBackdrop ? root.poster : ""
        strength: 0.35
    }

    PosterImage {
        id: cover
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacingM
        width: height * 0.75
        path: root.poster

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.stat ? root.tracker.openApp(root.stat.app.id) : root.tracker.openWindow()
        }
    }

    Column {
        id: info
        anchors.left: cover.right
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.spacingL
        anchors.rightMargin: Theme.spacingM
        spacing: Theme.spacingXS

        Row {
            spacing: Theme.spacingS

            StatusChip {
                tracker: root.tracker
            }

            StyledText {
                visible: !root.live
                anchors.verticalCenter: parent.verticalCenter
                text: root.stat ? "Last tracked" : "Nothing tracked yet"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }
        }

        StyledText {
            width: parent.width
            text: Utils.displayName(root.stat?.app) || (root.tracker?.currentName ?? "")
            font.pixelSize: Theme.fontSizeXLarge
            font.weight: Font.Bold
            color: Theme.surfaceText
            elide: Text.ElideRight
            maximumLineCount: 2
        }

        Row {
            width: parent.width
            spacing: Theme.spacingS

            StyledText {
                width: Math.min(implicitWidth, parent.width - (pauseButton.visible ? pauseButton.width + parent.spacing : 0))
                anchors.verticalCenter: parent.verticalCenter
                text: root.live ? `Session ${Utils.fmtMinutes(root.tracker.sessionMinutes)} · since ${root.tracker.sessionStart}` : root.stat ? `Today ${Utils.fmtMinutes(root.stat.today_duration)} · ${Utils.fmtMinutes(root.stat.total_duration)} total` : ""
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceText
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

            DankActionButton {
                id: pauseButton
                visible: root.tracker?.connected ?? false
                anchors.verticalCenter: parent.verticalCenter
                iconName: root.tracker?.paused ? "play_arrow" : "pause"
                tooltipText: root.tracker?.paused ? "Resume" : "Pause"
                onClicked: root.tracker.togglePause()
            }
        }
    }
}
