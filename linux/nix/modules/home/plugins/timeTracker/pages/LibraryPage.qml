import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "../components"
import "../utils.js" as Utils

ColumnLayout {
    id: root

    property var tracker: null
    readonly property var games: {
        const q = toolbar.query;
        const list = (tracker?.stats ?? []).filter(s => Utils.displayName(s.app).toLowerCase().includes(q) || s.app.name.toLowerCase().includes(q));
        const lastPlayed = tracker?.lastPlayed ?? {};
        switch (toolbar.currentIndex) {
        case 1:
            return list.sort((a, b) => (lastPlayed[b.app.id] ?? "").localeCompare(lastPlayed[a.app.id] ?? ""));
        case 2:
            return list.sort((a, b) => Utils.displayName(a.app).localeCompare(Utils.displayName(b.app)));
        default:
            return list.sort((a, b) => b.total_duration - a.total_duration);
        }
    }

    spacing: Theme.spacingXS

    PageToolbar {
        id: toolbar
        Layout.fillWidth: true
        Layout.leftMargin: Theme.spacingS
        Layout.rightMargin: Theme.spacingS
        filters: ["Most played", "Recent", "A–Z"]

        DankButton {
            text: "Add game"
            iconName: "add"
            enabled: root.tracker?.connected ?? false
            onClicked: addPopup.open()
        }
    }

    AddGamePopup {
        id: addPopup
        tracker: root.tracker
    }

    DankGridView {
        id: grid
        readonly property int columns: Math.max(2, Math.floor(width / 190))
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: width / columns
        cellHeight: (cellWidth - Theme.spacingM) * 1.5 + 64
        model: root.games
        onOriginYChanged: console.warn("TTDEBUG originY", originY, "contentY", contentY, "contentHeight", contentHeight, "height", height, "count", count)
        onContentYChanged: {
            const first = itemAtIndex(0);
            if (first && first.y > contentY + 1)
                console.warn("TTDEBUG gap", first.y - contentY, "item0.y", first.y, "contentY", contentY, "originY", originY, "contentHeight", contentHeight, "height", height, "y", y);
        }

        delegate: Item {
            id: card
            required property var modelData
            width: grid.cellWidth
            height: grid.cellHeight

            Column {
                anchors.fill: parent
                anchors.margins: Theme.spacingS
                spacing: Theme.spacingXS

                PosterImage {
                    width: parent.width
                    height: width * 1.5
                    path: root.tracker?.posterFor(card.modelData.app) ?? ""

                    StyledRect {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Theme.spacingXS
                        width: deleteButton.width
                        height: deleteButton.height
                        radius: width / 2
                        color: Theme.withAlpha(Theme.surfaceContainer, 0.85)
                        visible: hover.containsMouse || deleteButton.confirming

                        DeleteButton {
                            id: deleteButton
                            onConfirmed: root.tracker.deleteProcess(card.modelData.app.name)
                        }
                    }
                }

                StyledText {
                    width: parent.width
                    text: Utils.displayName(card.modelData.app)
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: deleteButton.confirming ? "Click again to delete" : `${Utils.fmtMinutes(card.modelData.total_duration)} · ${card.modelData.app.launches}× · ${root.tracker?.lastPlayed[card.modelData.app.id] ?? "never"}`
                    font.pixelSize: Theme.fontSizeSmall
                    color: deleteButton.confirming ? Theme.error : Theme.surfaceVariantText
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                anchors.fill: parent
                z: -1
                cursorShape: Qt.PointingHandCursor
                onClicked: root.tracker.openApp(card.modelData.app.id)
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }
        }
    }
}
