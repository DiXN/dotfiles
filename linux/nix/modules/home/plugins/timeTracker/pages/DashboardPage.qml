import QtQuick
import qs.Common
import qs.Widgets
import "../components"
import "../utils.js" as Utils

DankFlickable {
    id: root

    property var tracker: null

    clip: true
    contentHeight: column.implicitHeight

    Column {
        id: column
        width: root.width
        spacing: Theme.spacingL

        HeroCard {
            width: parent.width
            height: 220
            tracker: root.tracker
            showBackdrop: false
        }

        TileRow {
            width: parent.width
            tiles: [
                {
                    "icon": "today",
                    "label": "Today's playtime",
                    "value": Utils.fmtMinutes(root.tracker?.todayTotal)
                },
                {
                    "icon": "date_range",
                    "label": "This week",
                    "value": Utils.fmtMinutes(root.tracker?.weekTotal)
                },
                {
                    "icon": "calendar_month",
                    "label": "This month",
                    "value": Utils.fmtMinutes(root.tracker?.monthTotal)
                },
                {
                    "icon": "sports_esports",
                    "label": "Games library",
                    "value": String(root.tracker?.stats.length ?? 0)
                }
            ]
        }

        WeekSummary {
            width: parent.width
            spacing: Theme.spacingL
            tracker: root.tracker
            gameLimit: 8
        }
    }
}
