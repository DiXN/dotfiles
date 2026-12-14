import QtQuick
import QtQuick.Controls
import qs.Common
import qs.Widgets

Popup {
    id: root

    property string title: ""
    property string subtitle: ""
    property string poster: ""
    property real preferredWidth: 520
    readonly property real cornerRadius: Theme.cornerRadius * 1.5
    default property alias content: column.data

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(preferredWidth, (parent?.width ?? preferredWidth) - Theme.spacingXL * 2)
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    background: Rectangle {
        color: Theme.surfaceContainer
        radius: root.cornerRadius
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.5)
    }

    contentItem: Item {
        implicitHeight: Math.min(header.height + column.implicitHeight + Theme.spacingXL * 2 + Theme.spacingL, (root.parent?.height ?? 900) - Theme.spacingXL * 2)

        PosterBackdrop {
            width: parent.width
            height: header.height + Theme.spacingXL * 3
            radius: root.cornerRadius
            strength: 0.45
            path: root.poster
        }

        Item {
            id: header
            x: Theme.spacingXL
            y: Theme.spacingXL
            width: parent.width - Theme.spacingXL * 2
            height: 72

            PosterImage {
                id: cover
                height: parent.height
                width: height * 0.75
                path: root.poster
            }

            Column {
                anchors.left: cover.right
                anchors.right: closeButton.left
                anchors.leftMargin: Theme.spacingL
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXS

                StyledText {
                    text: root.title
                    font.pixelSize: Theme.fontSizeXLarge + 4
                    font.weight: Font.Bold
                    color: Theme.surfaceText
                }

                StyledText {
                    width: parent.width
                    text: root.subtitle
                    font.pixelSize: Theme.fontSizeMedium
                    color: Theme.surfaceVariantText
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
            }

            DankActionButton {
                id: closeButton
                anchors.right: parent.right
                anchors.top: parent.top
                iconName: "close"
                tooltipText: "Close"
                onClicked: root.close()
            }
        }

        DankFlickable {
            id: body
            anchors.top: header.bottom
            anchors.topMargin: Theme.spacingL
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingXL
            contentHeight: column.implicitHeight
            clip: true

            Column {
                id: column
                x: Theme.spacingXL
                width: body.width - Theme.spacingXL * 2
                spacing: Theme.spacingL
            }
        }
    }
}
