import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

Column {
    id: root

    property var tracker: null
    property var rows: []
    property bool byMonth: true
    property bool editable: false
    property int max: Math.max(1, ...rows.map(r => r.duration))
    readonly property var months: {
        const items = rows.map(r => ({
                    "to": r.date,
                    "total": r.duration,
                    "row": r
                }));
        if (byMonth)
            return Utils.byMonth(items);
        return [{
                "label": "",
                "total": 0,
                "groups": items
            }];
    }

    spacing: Theme.spacingXS

    Repeater {
        model: root.months

        delegate: Item {
            id: sessionMonth
            required property var modelData
            width: parent.width
            height: sessionColumn.implicitHeight

            Rectangle {
                x: Theme.spacingS - 1
                y: sessionHeader.height + Theme.spacingXS
                width: 2
                height: parent.height - y
                color: Theme.withAlpha(Theme.primary, 0.25)
            }

            Column {
                id: sessionColumn
                width: parent.width
                spacing: Theme.spacingXS

                Item {
                    id: sessionHeader
                    width: parent.width
                    height: sessionMonth.modelData.label ? 36 : 0
                    visible: height > 0

                    StyledText {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        text: sessionMonth.modelData.label
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.Bold
                        color: Theme.surfaceText
                    }

                    StyledText {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: Utils.fmtMinutes(sessionMonth.modelData.total)
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.surfaceVariantText
                    }
                }

                Repeater {
                    model: sessionMonth.modelData.groups

                    delegate: Item {
                        id: session
                        required property var modelData
                        readonly property var cp: (root.tracker?.checkpointsById ?? {})[modelData.row.checkpoint_id] ?? null
                        property bool editing: false
                        width: parent.width
                        height: editing ? 44 : 32

                        HoverHandler {
                            id: sessionHover
                        }

                        Rectangle {
                            x: Theme.spacingS - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10
                            height: 10
                            radius: 5
                            color: session.cp?.color ?? Theme.primary
                            border.width: 2
                            border.color: Theme.surfaceContainer
                        }

                        DayBar {
                            visible: !session.editing
                            x: Theme.spacingS + Theme.spacingL
                            width: parent.width - x - (root.editable ? dayActions.width + Theme.spacingS : 0)
                            anchors.verticalCenter: parent.verticalCenter
                            labelWidth: 180
                            date: session.modelData.to
                            format: root.byMonth ? "dddd, d MMM" : "ddd, d MMM yyyy"
                            duration: session.modelData.total
                            max: root.max
                            barColor: session.cp?.color ?? Theme.primary
                            note: session.cp?.name ?? ""
                        }

                        Row {
                            id: dayActions
                            visible: root.editable && !session.editing
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: sessionHover.hovered || dayDelete.confirming ? 1 : 0

                            DankActionButton {
                                iconName: "edit"
                                buttonSize: 28
                                tooltipText: "Edit day"
                                onClicked: session.editing = true
                            }

                            DeleteButton {
                                id: dayDelete
                                hint: "Delete day"
                                onConfirmed: root.tracker.setDay(session.modelData.row.app_id, session.modelData.row.date.slice(0, 10), 0)
                            }
                        }

                        Loader {
                            active: session.editing
                            x: Theme.spacingS + Theme.spacingL
                            width: parent.width - x
                            anchors.verticalCenter: parent.verticalCenter

                            sourceComponent: DayEditor {
                                date: session.modelData.row.date
                                format: root.byMonth ? "dddd, d MMM" : "ddd, d MMM yyyy"
                                minutes: session.modelData.total
                                onCancelled: session.editing = false
                                onSaved: (date, minutes) => {
                                    session.editing = false;
                                    root.tracker.setDay(session.modelData.row.app_id, date, minutes);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
