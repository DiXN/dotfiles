import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "../utils.js" as Utils

TrackerPopup {
    id: root

    property var tracker: null
    property int appId: -1
    readonly property var app: tracker?.appsById[appId]?.app ?? null
    readonly property var appRows: tracker?.rowsFor(appId) ?? []
    readonly property var appCheckpoints: tracker?.checkpointsFor(appId) ?? []
    readonly property var swatches: ["#2196F3", "#4CAF50", "#FF9800", "#F44336", "#9C27B0", "#607D8B"]
    property string newColor: swatches[0]

    function createCheckpoint() {
        if (!nameField.text.trim())
            return;
        if (!Utils.isDate(dateField.text))
            return ToastService?.showError("Time Tracker: valid from must be YYYY-MM-DD");
        tracker.createCheckpoint(appId, nameField.text.trim(), descriptionField.text.trim(), dateField.text, newColor);
        nameField.text = "";
        descriptionField.text = "";
    }

    title: "Checkpoints"
    subtitle: Utils.displayName(app)
    poster: tracker?.posterFor(app) ?? ""

    SectionCard {
        width: parent.width
        title: "Your checkpoints"
        detail: root.appCheckpoints.length ? String(root.appCheckpoints.length) : ""

        StyledText {
            width: parent.width
            text: root.appCheckpoints.length ? "New sessions are tagged with the active checkpoint. Only one can be active at a time." : "None yet. Use checkpoints to group sessions, e.g. a playthrough or a season."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            bottomPadding: Theme.spacingXS
        }

        Repeater {
            model: root.appCheckpoints

            delegate: Item {
                id: cpRow
                required property var modelData
                readonly property var cpRows: root.appRows.filter(r => r.checkpoint_id === modelData.id)
                width: parent.width
                height: Math.max(48, cpInfo.implicitHeight + Theme.spacingS)

                Rectangle {
                    id: dot
                    width: 12
                    height: 12
                    radius: 6
                    color: cpRow.modelData.color || Theme.primary
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    id: cpInfo
                    anchors.left: dot.right
                    anchors.right: cpActions.left
                    anchors.leftMargin: Theme.spacingM
                    anchors.rightMargin: Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    StyledText {
                        width: parent.width
                        text: cpRow.modelData.name
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: Theme.surfaceText
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    StyledText {
                        width: parent.width
                        visible: !!cpRow.modelData.description
                        text: cpRow.modelData.description ?? ""
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceText
                    }

                    StyledText {
                        width: parent.width
                        text: cpDelete.confirming ? "Click again to delete" : `${cpRow.modelData.is_active ? "Active · " : ""}since ${Utils.fmtDay((cpRow.modelData.valid_from ?? "").slice(0, 10), "d MMM yyyy")} · ${Utils.fmtMinutes(Utils.sum(cpRow.cpRows, "duration"))}`
                        font.pixelSize: Theme.fontSizeSmall
                        color: cpDelete.confirming ? Theme.error : cpRow.modelData.is_active ? Theme.success : Theme.surfaceVariantText
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                }

                Row {
                    id: cpActions
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingXS

                    DankToggle {
                        checked: !!cpRow.modelData.is_active
                        anchors.verticalCenter: parent.verticalCenter
                        onToggled: checked => root.tracker.setCheckpointActive(cpRow.modelData, checked)
                    }

                    DeleteButton {
                        id: cpDelete
                        hint: "Delete checkpoint"
                        anchors.verticalCenter: parent.verticalCenter
                        onConfirmed: root.tracker.deleteCheckpoint(cpRow.modelData)
                    }
                }
            }
        }
    }

    SectionCard {
        width: parent.width
        title: "New checkpoint"

        Column {
            width: parent.width
            spacing: Theme.spacingM
            topPadding: Theme.spacingXS

            DankTextField {
                id: nameField
                width: parent.width
                placeholderText: "Name"
                leftIconName: "flag"
                onAccepted: root.createCheckpoint()
            }

            DankTextField {
                id: descriptionField
                width: parent.width
                placeholderText: "Description (optional)"
                leftIconName: "notes"
                onAccepted: root.createCheckpoint()
            }

            DankTextField {
                id: dateField
                width: parent.width
                placeholderText: "Starts on (YYYY-MM-DD)"
                leftIconName: "calendar_today"
                text: Utils.daysAgo(0)
                onAccepted: root.createCheckpoint()
            }

            Item {
                width: parent.width
                height: createButton.height

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingS

                    Repeater {
                        model: root.swatches

                        delegate: Rectangle {
                            required property string modelData
                            width: 26
                            height: 26
                            radius: 13
                            color: modelData
                            border.width: root.newColor === modelData ? 2 : 0
                            border.color: Theme.surfaceText

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.newColor = parent.modelData
                            }
                        }
                    }
                }

                DankButton {
                    id: createButton
                    anchors.right: parent.right
                    text: "Create"
                    iconName: "add"
                    enabled: (root.tracker?.connected ?? false) && nameField.text.trim() !== ""
                    onClicked: root.createCheckpoint()
                }
            }
        }
    }
}
