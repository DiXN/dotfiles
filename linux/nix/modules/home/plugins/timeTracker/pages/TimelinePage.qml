import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "../components"
import "../utils.js" as Utils

ColumnLayout {
    id: root

    property var tracker: null
    readonly property var periods: ["all", "today", "yesterday", "week", "lastWeek", "month", "lastMonth"]
    readonly property var rows: {
        const q = toolbar.query;
        return Utils.inPeriod(tracker?.timeline ?? [], periods[toolbar.currentIndex]).filter(r => !q || Utils.displayName(tracker.appsById[r.app_id]?.app).toLowerCase().includes(q));
    }
    readonly property var groups: Utils.groupRuns(rows)
    readonly property int maxGroup: Math.max(1, ...groups.map(g => g.total))
    readonly property real railX: Theme.spacingM
    property int shown: 40
    property var expanded: ({})

    function toggle(key) {
        expanded = Object.assign({}, expanded, {
            [key]: !expanded[key]
        });
    }

    onRowsChanged: shown = 40
    spacing: Theme.spacingM

    PageToolbar {
        id: toolbar
        Layout.fillWidth: true
        filters: ["All", "Today", "Yesterday", "This week", "Last week", "This month", "Last month"]

        StyledText {
            text: Utils.fmtMinutes(Utils.sum(root.rows, "duration"))
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.surfaceText
        }
    }

    DankListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: Theme.spacingL
        model: Utils.byMonth(root.groups.slice(0, root.shown))

        delegate: Item {
            id: month
            required property var modelData
            width: list.width
            height: monthColumn.implicitHeight

            Rectangle {
                x: root.railX - 1
                y: monthHeader.height
                width: 2
                height: parent.height - y - Theme.spacingL
                color: Theme.withAlpha(Theme.primary, 0.25)
            }

            Column {
                id: monthColumn
                width: parent.width
                spacing: Theme.spacingS

                Item {
                    id: monthHeader
                    width: parent.width
                    height: 40

                    StyledText {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.spacingXS
                        text: month.modelData.label
                        font.pixelSize: Theme.fontSizeXLarge
                        font.weight: Font.Bold
                        color: Theme.surfaceText
                    }

                    StyledText {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.spacingXS
                        text: Utils.fmtMinutes(month.modelData.total)
                        font.pixelSize: Theme.fontSizeLarge
                        color: Theme.surfaceVariantText
                    }
                }

                Repeater {
                    model: month.modelData.groups

                    delegate: Item {
                        id: entry
                        required property var modelData
                        readonly property var stat: root.tracker?.appsById[modelData.app_id] ?? null
                        readonly property string key: modelData.app_id + "@" + modelData.to
                        readonly property bool multi: modelData.rows.length > 1
                        readonly property bool open: multi && !!root.expanded[key]
                        readonly property var cp: root.tracker?.checkpointsById?.[modelData.rows.find(r => r.checkpoint_id)?.checkpoint_id] ?? null
                        width: parent.width
                        height: card.height

                        Rectangle {
                            x: root.railX - width / 2
                            y: Theme.spacingM + 32 - height / 2
                            width: 12
                            height: 12
                            radius: 6
                            color: entry.modelData.to === Utils.daysAgo(0) ? Theme.success : Theme.primary
                            border.width: 3
                            border.color: Theme.surfaceContainer
                        }

                        StyledRect {
                            id: card
                            x: root.railX + Theme.spacingL
                            width: parent.width - x
                            height: cardColumn.implicitHeight + Theme.spacingM * 2
                            radius: Theme.cornerRadius
                            color: cardMouse.containsMouse ? Theme.withAlpha(Theme.surfaceContainerHighest, 0.7) : Theme.withAlpha(Theme.surfaceContainerHigh, 0.6)

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: entry.multi ? root.toggle(entry.key) : root.tracker.openApp(entry.modelData.app_id)
                            }

                            Column {
                                id: cardColumn
                                x: Theme.spacingM
                                y: Theme.spacingM
                                width: parent.width - Theme.spacingM * 2
                                spacing: Theme.spacingS

                                Item {
                                    width: parent.width
                                    height: 64

                                    PosterImage {
                                        id: thumb
                                        height: parent.height
                                        width: height * 0.75
                                        path: root.tracker?.posterFor(entry.stat?.app) ?? ""
                                    }

                                    Column {
                                        anchors.left: thumb.right
                                        anchors.right: trailing.left
                                        anchors.leftMargin: Theme.spacingM
                                        anchors.rightMargin: Theme.spacingM
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: Theme.spacingXS

                                        StyledText {
                                            width: parent.width
                                            text: Utils.displayName(entry.stat?.app) || `App #${entry.modelData.app_id}`
                                            font.pixelSize: Theme.fontSizeLarge
                                            font.weight: Font.Medium
                                            color: Theme.surfaceText
                                            elide: Text.ElideRight
                                        }

                                        Row {
                                            width: parent.width
                                            spacing: Theme.spacingS

                                            StyledText {
                                                text: entry.multi ? `${Utils.fmtDay(entry.modelData.from, "d MMM")} – ${Utils.fmtDay(entry.modelData.to, "d MMM")} · ${entry.modelData.rows.length} days` : Utils.fmtDay(entry.modelData.to, "dddd, d MMM")
                                                font.pixelSize: Theme.fontSizeSmall
                                                color: Theme.surfaceVariantText
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            DankIcon {
                                                visible: !!entry.cp
                                                name: "bookmark"
                                                size: Theme.iconSizeSmall
                                                color: entry.cp?.color ?? Theme.primary
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            StyledText {
                                                visible: !!entry.cp
                                                text: entry.cp?.name ?? ""
                                                font.pixelSize: Theme.fontSizeSmall
                                                color: Theme.surfaceVariantText
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }

                                        ShareBar {
                                            width: parent.width
                                            value: entry.modelData.total / root.maxGroup
                                        }
                                    }

                                    Row {
                                        id: trailing
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: Theme.spacingXS

                                        StyledText {
                                            text: Utils.fmtMinutes(entry.modelData.total)
                                            font.pixelSize: Theme.fontSizeLarge
                                            font.weight: Font.Bold
                                            color: Theme.surfaceText
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        DankIcon {
                                            visible: entry.multi
                                            name: entry.open ? "expand_less" : "expand_more"
                                            size: Theme.iconSize
                                            color: Theme.surfaceVariantText
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        DankActionButton {
                                            visible: entry.multi
                                            iconName: "open_in_new"
                                            buttonSize: 28
                                            tooltipText: "Open game"
                                            anchors.verticalCenter: parent.verticalCenter
                                            onClicked: root.tracker.openApp(entry.modelData.app_id)
                                        }
                                    }
                                }

                                Repeater {
                                    model: entry.open ? entry.modelData.rows : []

                                    delegate: DayBar {
                                        required property var modelData
                                        readonly property var cp: root.tracker?.checkpointsById?.[modelData.checkpoint_id] ?? null
                                        x: thumb.width + Theme.spacingM
                                        width: parent.width - x - 64
                                        date: modelData.date
                                        duration: modelData.duration
                                        max: Math.max(...entry.modelData.rows.map(r => r.duration))
                                        barColor: cp?.color ?? Theme.primary
                                        note: cp?.name ?? ""
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        footer: Item {
            width: list.width
            height: root.groups.length > root.shown ? 64 : 0
            visible: height > 0

            DankButton {
                anchors.centerIn: parent
                text: `Show more (${root.groups.length - root.shown} left)`
                iconName: "expand_more"
                onClicked: root.shown += 40
            }
        }
    }
}
