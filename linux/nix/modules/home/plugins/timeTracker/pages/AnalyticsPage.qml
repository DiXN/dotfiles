import QtQuick
import qs.Common
import qs.Widgets
import "../components"
import "../utils.js" as Utils

DankFlickable {
    id: root

    property var tracker: null
    readonly property var stats: tracker?.stats ?? []
    readonly property int allTime: Utils.sum(stats, "total_duration")
    readonly property int launches: stats.reduce((sum, s) => sum + s.app.launches, 0)
    readonly property var longest: stats.reduce((best, s) => !best || s.app.longest_session > best.app.longest_session ? s : best, null)
    readonly property var ranked: stats.slice().sort((a, b) => b.total_duration - a.total_duration)
    property bool showAllGames: false
    property var openApps: ({})

    clip: true
    contentHeight: column.implicitHeight

    Column {
        id: column
        width: root.width
        spacing: Theme.spacingL

        TileRow {
            width: parent.width
            tiles: [
                {
                    "icon": "hourglass_bottom",
                    "label": "All time",
                    "value": Utils.fmtMinutes(root.allTime)
                },
                {
                    "icon": "timelapse",
                    "label": "Average session",
                    "value": Utils.fmtMinutes(root.launches ? root.allTime / root.launches : 0)
                },
                {
                    "icon": "emoji_events",
                    "label": root.longest ? "Longest · " + Utils.displayName(root.longest.app) : "Longest session",
                    "value": Utils.fmtMinutes(root.longest?.app.longest_session)
                },
                {
                    "icon": "event_available",
                    "label": "Days played",
                    "value": String(new Set((root.tracker?.timeline ?? []).map(r => r.date)).size)
                }
            ]
        }

        SectionCard {
            width: parent.width
            title: "Last 30 days"
            detail: Utils.fmtMinutes(Utils.sum(month.points, "value"))

            BarChart {
                id: month
                width: parent.width
                labelEvery: 5
                points: Utils.dailyTotals(root.tracker?.timeline ?? [], 30)
            }
        }

        SectionCard {
            width: parent.width
            title: "Playtime by weekday"

            BarChart {
                width: parent.width
                points: Utils.weekdayTotals(root.tracker?.timeline ?? [])
            }
        }

        SectionCard {
            width: parent.width
            title: "Playtime per year"

            BarChart {
                width: parent.width
                showValues: true
                points: Utils.yearTotals(root.tracker?.timeline ?? [])
            }
        }

        SectionCard {
            width: parent.width
            title: root.showAllGames ? "All games" : "All-time top games"
            detail: `${root.ranked.length} games`

            Repeater {
                model: root.showAllGames ? root.ranked : root.ranked.slice(0, 10)

                delegate: Column {
                    id: topGame
                    required property var modelData
                    readonly property bool open: !!root.openApps[modelData.app.id]
                    width: parent.width
                    spacing: Theme.spacingS

                    GameRow {
                        width: parent.width
                        tracker: root.tracker
                        stat: topGame.modelData
                        share: root.tracker?.maxTotal ? topGame.modelData.total_duration / root.tracker.maxTotal : 0
                        expandable: true
                        expanded: topGame.open
                        onToggled: root.openApps = Object.assign({}, root.openApps, {
                            [topGame.modelData.app.id]: !topGame.open
                        })
                    }

                    SessionList {
                        visible: topGame.open
                        x: Theme.spacingL
                        width: parent.width - x
                        tracker: root.tracker
                        rows: topGame.open ? root.tracker.rowsFor(topGame.modelData.app.id) : []
                    }
                }
            }

            DankButton {
                visible: root.ranked.length > 10
                text: root.showAllGames ? "Show top 10" : `Show all ${root.ranked.length} games`
                iconName: root.showAllGames ? "expand_less" : "expand_more"
                buttonHeight: 32
                onClicked: root.showAllGames = !root.showAllGames
            }
        }
    }
}
