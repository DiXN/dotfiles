import QtQuick
import qs.Common
import qs.Widgets
import "../utils.js" as Utils

TrackerPopup {
    id: root

    property var tracker: null
    property var app: null
    readonly property int timelineTotal: Utils.sum(tracker?.rowsFor(app?.id) ?? [], "duration")
    readonly property real total: Utils.parseDuration(totalField.text)
    readonly property real longest: Utils.parseDuration(longestField.text)
    readonly property bool valid: !isNaN(total) && !isNaN(longest) && /^\d+$/.test(launchesField.text.trim()) && (!longestOnField.text.trim() || Utils.isDate(longestOnField.text.trim()))

    function save() {
        if (!valid)
            return;
        const fields = {
            "duration": total,
            "launches": parseInt(launchesField.text),
            "longest_session": longest
        };
        if (nameField.text.trim() !== Utils.displayName(app))
            fields.product_name = nameField.text.trim();
        if (longestOnField.text.trim())
            fields.longest_session_on = longestOnField.text.trim();
        tracker.updateApp(app.id, fields);
        close();
    }

    title: "Edit stats"
    subtitle: Utils.displayName(app)
    poster: tracker?.posterFor(app) ?? ""

    onOpened: {
        nameField.text = Utils.displayName(app);
        totalField.text = Utils.fmtMinutes(app?.duration);
        launchesField.text = String(app?.launches ?? 0);
        longestField.text = Utils.fmtMinutes(app?.longest_session);
        longestOnField.text = (app?.longest_session_on ?? "").slice(0, 10);
    }

    SectionCard {
        width: parent.width
        title: "Name"

        LabeledField {
            id: nameField
            width: parent.width
            label: "Display name"
            leftIconName: "sports_esports"
            hint: `Tracks the process ${root.app?.name ?? ""}`
            onAccepted: root.save()
        }
    }

    SectionCard {
        width: parent.width
        title: "Stats"

        Grid {
            id: grid
            readonly property real cellWidth: (width - columnSpacing) / 2
            width: parent.width
            columns: 2
            columnSpacing: Theme.spacingM
            rowSpacing: Theme.spacingS

            LabeledField {
                id: totalField
                width: grid.cellWidth
                label: "Total playtime"
                leftIconName: "schedule"
                valid: !isNaN(root.total)
                hint: root.total !== root.timelineTotal ? `Days add up to ${Utils.fmtMinutes(root.timelineTotal)}` : "Matches the daily history"
                onAccepted: root.save()
            }

            LabeledField {
                id: launchesField
                width: grid.cellWidth
                label: "Launches"
                leftIconName: "rocket_launch"
                valid: /^\d+$/.test(text.trim())
                onAccepted: root.save()
            }

            LabeledField {
                id: longestField
                width: grid.cellWidth
                label: "Longest session"
                leftIconName: "timer"
                valid: !isNaN(root.longest)
                onAccepted: root.save()
            }

            LabeledField {
                id: longestOnField
                width: grid.cellWidth
                label: "Longest session on"
                placeholderText: "YYYY-MM-DD"
                leftIconName: "event"
                valid: !text.trim() || Utils.isDate(text.trim())
                onAccepted: root.save()
            }
        }
    }

    Item {
        width: parent.width
        height: saveButton.height

        StyledText {
            anchors.left: parent.left
            anchors.right: saveButton.left
            anchors.rightMargin: Theme.spacingM
            anchors.verticalCenter: parent.verticalCenter
            text: "Durations accept 12h 30m, 90m or 1:30. Edit single days under Gaming sessions."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DankButton {
            id: saveButton
            anchors.right: parent.right
            text: "Save"
            iconName: "check"
            enabled: root.valid && (root.tracker?.connected ?? false)
            onClicked: root.save()
        }
    }
}
