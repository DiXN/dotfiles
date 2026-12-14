import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "../components"
import "../utils.js" as Utils

DankFlickable {
    id: root

    property var tracker: null
    readonly property int appId: tracker?.selectedAppId ?? -1
    readonly property var stat: tracker?.appsById[appId] ?? null
    readonly property var app: stat?.app ?? null
    readonly property var appRows: tracker?.rowsFor(appId) ?? []
    readonly property var appCheckpoints: tracker?.checkpointsFor(appId) ?? []
    readonly property var activeCheckpoint: appCheckpoints.find(c => c.is_active) ?? null

    readonly property var ranges: ["today", "7d", "30d", "all"]
    readonly property var rangeLabels: ["Today", "Last 7 days", "Last 30 days", "All time"]
    readonly property var checkpoint: checkpointChips.currentIndex > 0 ? appCheckpoints[checkpointChips.currentIndex - 1] ?? null : null
    readonly property var rows: Utils.inPeriod(appRows, ranges[rangeChips.currentIndex]).filter(r => !checkpoint || r.checkpoint_id === checkpoint.id)
    readonly property int total: Utils.sum(rows, "duration")
    readonly property int longest: Math.max(0, ...rows.map(r => r.duration))
    readonly property int spanDays: [1, 7, 30, 1][rangeChips.currentIndex]
    readonly property var sessions: {
        const list = rows.slice();
        switch (sortChips.currentIndex) {
        case 1:
            return list.reverse();
        case 2:
            return list.sort((a, b) => b.duration - a.duration);
        case 3:
            return list.sort((a, b) => a.duration - b.duration);
        default:
            return list;
        }
    }
    property bool addingDay: false
    property int shown: 10

    onAppIdChanged: {
        rangeChips.currentIndex = 3;
        checkpointChips.currentIndex = 0;
        shown = 10;
        addingDay = false;
        contentY = 0;
    }

    clip: true
    contentHeight: column.implicitHeight

    CheckpointsPopup {
        id: checkpointsPopup
        tracker: root.tracker
        appId: root.appId
    }

    EditStatsPopup {
        id: editPopup
        tracker: root.tracker
        app: root.app
    }

    PosterPopup {
        id: posterPopup
        tracker: root.tracker
        app: root.app
    }

    Column {
        id: column
        width: root.width
        spacing: Theme.spacingL

        Item {
            width: parent.width
            height: 220

            PosterImage {
                id: cover
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: height * 2 / 3
                path: root.tracker?.posterFor(root.app) ?? ""

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 72
                    opacity: coverMouse.containsMouse ? 1 : 0
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "transparent"
                        }
                        GradientStop {
                            position: 1
                            color: Qt.rgba(0, 0, 0, 0.75)
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.shortDuration
                        }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.spacingM
                        spacing: Theme.spacingXS

                        DankIcon {
                            name: "image"
                            size: Theme.iconSizeSmall
                            color: "white"
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            text: "Change poster"
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            color: "white"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    id: coverMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: posterPopup.open()
                }
            }

            Column {
                anchors.left: cover.right
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: Theme.spacingL
                spacing: Theme.spacingXS

                StyledText {
                    text: root.app?.name ?? ""
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                StyledText {
                    width: parent.width
                    text: Utils.displayName(root.app)
                    font.pixelSize: Theme.fontSizeXLarge + 8
                    font.weight: Font.Bold
                    color: titleMouse.containsMouse ? Theme.primary : Theme.surfaceText
                    elide: Text.ElideRight

                    MouseArea {
                        id: titleMouse
                        width: Math.min(parent.implicitWidth, parent.width)
                        height: parent.height
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editPopup.open()
                    }
                }

                StyledText {
                    text: `${Utils.fmtMinutes(root.stat?.total_duration)} total playtime`
                    font.pixelSize: Theme.fontSizeLarge
                    color: Theme.surfaceText
                }

                Row {
                    spacing: Theme.spacingS
                    topPadding: Theme.spacingS

                    DankButton {
                        text: root.appCheckpoints.length ? `Checkpoints (${root.appCheckpoints.length})` : "Add checkpoint"
                        iconName: "flag"
                        buttonHeight: 32
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: checkpointsPopup.open()
                    }

                    DankButton {
                        text: "Edit stats"
                        iconName: "edit"
                        buttonHeight: 32
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: editPopup.open()
                    }

                    StyledRect {
                        visible: !!root.activeCheckpoint
                        height: 32
                        width: activeRow.implicitWidth + Theme.spacingM * 2
                        radius: height / 2
                        color: Theme.withAlpha(Theme.success, 0.15)
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: checkpointsPopup.open()
                        }

                        Row {
                            id: activeRow
                            anchors.centerIn: parent
                            spacing: Theme.spacingXS

                            DankIcon {
                                name: "flag"
                                size: Theme.iconSizeSmall
                                color: Theme.success
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            StyledText {
                                text: root.activeCheckpoint?.name ?? ""
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.success
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }

                    DeleteButton {
                        id: deleteApp
                        hint: "Stop tracking and delete history"
                        anchors.verticalCenter: parent.verticalCenter
                        onConfirmed: {
                            root.tracker.deleteProcess(root.app.name);
                            root.tracker.selectedAppId = -1;
                        }
                    }

                    StyledText {
                        visible: deleteApp.confirming
                        text: "Click again to delete all history"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.error
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }

        TileRow {
            width: parent.width
            tiles: [
                {
                    "icon": "rocket_launch",
                    "label": "Launches",
                    "value": String(root.app?.launches ?? 0)
                },
                {
                    "icon": "timelapse",
                    "label": "Average session",
                    "value": Utils.fmtMinutes(root.app?.launches ? root.stat.total_duration / root.app.launches : 0)
                },
                {
                    "icon": "emoji_events",
                    "label": "Longest session",
                    "value": Utils.fmtMinutes(root.app?.longest_session),
                    "detail": root.app?.longest_session_on ? Utils.fmtDay(root.app.longest_session_on.slice(0, 10), "d MMM yyyy") : ""
                },
                {
                    "icon": "event",
                    "label": "Last played",
                    "value": root.tracker?.lastPlayed[root.appId] ? Utils.fmtDay(root.tracker.lastPlayed[root.appId], "d MMM yyyy") : "Never"
                }
            ]
        }

        RowLayout {
            width: parent.width
            spacing: Theme.spacingL

            DankFilterChips {
                id: rangeChips
                Layout.fillWidth: true
                model: root.rangeLabels
                currentIndex: 3
                showCheck: false
            }

            DankFilterChips {
                id: checkpointChips
                Layout.fillWidth: true
                visible: root.appCheckpoints.length > 0
                model: ["All checkpoints"].concat(root.appCheckpoints.map(c => c.name))
                showCheck: false
            }
        }

        SectionCard {
            width: parent.width
            title: "Usage statistics · " + root.rangeLabels[rangeChips.currentIndex]
            detail: root.checkpoint ? "Checkpoint " + root.checkpoint.name : ""

            TileRow {
                width: parent.width
                tiles: [
                    {
                        "icon": "format_list_numbered",
                        "label": "Days played",
                        "value": String(root.rows.length)
                    },
                    {
                        "icon": "hourglass_bottom",
                        "label": "Total time",
                        "value": Utils.fmtMinutes(root.total)
                    },
                    {
                        "icon": "timelapse",
                        "label": "Avg per day played",
                        "value": Utils.fmtMinutes(root.rows.length ? root.total / root.rows.length : 0)
                    },
                    rangeChips.currentIndex === 3 ? {
                        "icon": "history",
                        "label": "First played",
                        "value": root.rows.length ? Utils.fmtDay(root.rows[root.rows.length - 1].date, "d MMM yyyy") : "—"
                    } : {
                        "icon": "calendar_month",
                        "label": "Daily average",
                        "value": Utils.fmtMinutes(root.total / root.spanDays)
                    },
                    {
                        "icon": "emoji_events",
                        "label": "Longest day",
                        "value": Utils.fmtMinutes(root.longest)
                    }
                ]
            }

            BarChart {
                width: parent.width
                visible: rangeChips.currentIndex > 0 && points.length > 0
                labelEvery: rangeChips.currentIndex === 2 ? 5 : 1
                points: [[], Utils.dailyTotals(root.rows, 7), Utils.dailyTotals(root.rows, 30), Utils.yearTotals(root.rows)][rangeChips.currentIndex]
            }
        }

        SectionCard {
            width: parent.width
            title: "Gaming sessions"
            detail: root.sessions.length > root.shown ? `Showing ${root.shown} of ${root.sessions.length} days` : `${root.sessions.length} days`

            Item {
                width: parent.width
                height: Math.max(sortChips.height, addDayButton.height)

                DankFilterChips {
                    id: sortChips
                    anchors.left: parent.left
                    anchors.right: addDayButton.left
                    anchors.rightMargin: Theme.spacingM
                    anchors.verticalCenter: parent.verticalCenter
                    model: ["Newest", "Oldest", "Longest", "Shortest"]
                    showCheck: false
                }

                DankButton {
                    id: addDayButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Add day"
                    iconName: "add"
                    buttonHeight: 32
                    onClicked: root.addingDay = true
                }
            }

            Loader {
                active: root.addingDay
                visible: active
                width: parent.width

                sourceComponent: DayEditor {
                    dateEditable: true
                    date: Utils.daysAgo(0)
                    onCancelled: root.addingDay = false
                    onSaved: (date, minutes) => {
                        root.addingDay = false;
                        const existing = root.appRows.find(r => r.date.slice(0, 10) === date);
                        root.tracker.setDay(root.appId, date, minutes + (existing?.duration ?? 0));
                    }
                }
            }

            SessionList {
                width: parent.width
                tracker: root.tracker
                rows: root.sessions.slice(0, root.shown)
                byMonth: sortChips.currentIndex < 2
                max: root.longest
                editable: true
            }

            StyledText {
                visible: root.sessions.length === 0
                text: "No sessions in this range"
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceVariantText
            }

            DankButton {
                visible: root.sessions.length > 10
                text: root.shown < root.sessions.length ? `Show more (${root.sessions.length - root.shown} left)` : "Show less"
                iconName: root.shown < root.sessions.length ? "expand_more" : "expand_less"
                buttonHeight: 32
                onClicked: root.shown = root.shown < root.sessions.length ? root.shown + 30 : 10
            }
        }
    }
}
