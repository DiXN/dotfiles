import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

TrackerPopup {
    id: root

    property var tracker: null
    property var app: null
    property var results: []
    property bool searching: false

    function search() {
        if (!searchField.text.trim())
            return;
        searching = true;
        tracker.searchPosters(searchField.text.trim(), 8, list => {
            results = list;
            searching = false;
        });
    }

    function apply(source) {
        tracker.setPoster(app, source);
        close();
    }

    preferredWidth: 640
    title: "Poster"
    subtitle: Utils.displayName(app)
    poster: tracker?.posterFor(app) ?? ""

    onOpened: {
        searchField.text = Utils.displayName(app);
        fileField.text = "";
        results = [];
        search();
    }

    SectionCard {
        width: parent.width
        title: "Search RAWG"

        DankTextField {
            id: searchField
            width: parent.width
            placeholderText: "Game title"
            leftIconName: "search"
            onAccepted: root.search()
        }

        Item {
            width: parent.width
            height: 160
            visible: root.searching

            DankSpinner {
                anchors.centerIn: parent
                size: 32
            }
        }

        StyledText {
            width: parent.width
            visible: !root.searching && root.results.length === 0
            text: "No results. Try a different title."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            topPadding: Theme.spacingXS
        }

        Grid {
            id: grid
            readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
            width: parent.width
            columns: 4
            visible: !root.searching
            spacing: Theme.spacingS
            topPadding: Theme.spacingXS

            Repeater {
                model: root.results

                delegate: StyledRect {
                    id: result
                    required property var modelData
                    width: grid.cellWidth
                    height: width * 1.5
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHighest
                    clip: true
                    border.width: resultMouse.containsMouse ? 2 : 0
                    border.color: Theme.primary

                    Image {
                        id: thumbnail
                        anchors.fill: parent
                        source: result.modelData.url.replace("/media/", "/media/resize/420/-/")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    DankSpinner {
                        anchors.centerIn: parent
                        size: 24
                        visible: thumbnail.status === Image.Loading
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: resultLabel.implicitHeight + Theme.spacingS * 2
                        color: Qt.rgba(0, 0, 0, 0.6)

                        StyledText {
                            id: resultLabel
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: Theme.spacingS
                            text: result.modelData.released ? `${result.modelData.name} (${result.modelData.released.slice(0, 4)})` : result.modelData.name
                            font.pixelSize: Theme.fontSizeSmall
                            color: "white"
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: resultMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.apply(result.modelData.url)
                    }
                }
            }
        }
    }

    SectionCard {
        width: parent.width
        title: "From file or URL"

        Item {
            width: parent.width
            height: useButton.height

            DankTextField {
                id: fileField
                anchors.left: parent.left
                anchors.right: useButton.left
                anchors.rightMargin: Theme.spacingM
                height: parent.height
                placeholderText: "~/Pictures/cover.jpg or https://…"
                leftIconName: "image"
                onAccepted: useButton.clicked()
            }

            DankButton {
                id: useButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "Use"
                iconName: "check"
                enabled: fileField.text.trim() !== ""
                onClicked: root.apply(fileField.text.trim())
            }
        }
    }
}
