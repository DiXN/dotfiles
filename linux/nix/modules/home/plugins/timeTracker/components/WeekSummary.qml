import QtQuick
import qs.Common
import "../utils.js" as Utils

Column {
    id: root

    property var tracker: null
    property int gameLimit: 5

    SectionCard {
        width: parent.width
        title: "Last 7 days"
        detail: Utils.fmtMinutes(Utils.sum(week.points, "value"))

        BarChart {
            id: week
            width: parent.width
            points: Utils.dailyTotals(root.tracker?.timeline ?? [], 7)
        }
    }

    SectionCard {
        width: parent.width
        title: root.tracker?.weekTotal ? "Most played this week" : "Most played"

        Repeater {
            model: root.tracker?.games.slice(0, root.gameLimit) ?? []

            delegate: GameRow {
                required property var modelData
                width: parent.width
                tracker: root.tracker
                stat: modelData
            }
        }
    }
}
