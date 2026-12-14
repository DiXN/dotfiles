import QtQuick
import qs.Common
import qs.Widgets

TrackerPopup {
    id: root

    property var tracker: null
    property var windowTitles: ({})
    property string selectedPath: ""
    property int pending: 0
    readonly property var candidates: {
        const tracked = new Set((tracker?.stats ?? []).map(s => s.app.name));
        const byName = {};
        for (const p of tracker?.runningProcesses ?? []) {
            if (tracked.has(p.name))
                continue;
            if (!byName[p.name])
                byName[p.name] = {
                    "name": p.name,
                    "path": p.path,
                    "title": ""
                };
            byName[p.name].title = byName[p.name].title || (windowTitles[p.pid] ?? "");
        }
        const q = search.text.trim().toLowerCase();
        return Object.values(byName).filter(c => q ? (c.name + " " + c.title).toLowerCase().includes(q) : c.title).sort((a, b) => !a.title - !b.title || a.name.localeCompare(b.name)).slice(0, 6);
    }

    function select(candidate) {
        processField.text = candidate.name;
        nameField.text = candidate.title || candidate.name;
        selectedPath = candidate.path;
    }

    function add() {
        const name = processField.text.trim();
        if (!name)
            return;
        tracker.addProcess(name, selectedPath || name, nameField.text.trim());
        close();
    }

    title: "Add game"
    subtitle: nameField.text.trim() || "Pick a running app or enter a process name"
    poster: tracker?.posterFor({
        "name": processField.text.trim(),
        "product_name": nameField.text.trim()
    }) ?? ""

    onOpened: {
        search.text = "";
        processField.text = "";
        nameField.text = "";
        selectedPath = "";
        pending = 2;
        tracker?.fetchRunningProcesses();
        Proc.runCommand("timeTracker.windows", ["niri", "msg", "-j", "windows"], (out, code) => {
            const titles = {};
            if (code === 0)
                for (const w of JSON.parse(out))
                    if (w.pid)
                        titles[w.pid] = w.title ?? "";
            windowTitles = titles;
            pending = Math.max(0, pending - 1);
        });
    }

    Connections {
        target: root.tracker
        function onRunningProcessesChanged() {
            root.pending = Math.max(0, root.pending - 1);
        }
    }

    SectionCard {
        width: parent.width
        title: "Running now"
        detail: search.text ? "" : "Open windows"

        DankTextField {
            id: search
            width: parent.width
            placeholderText: "Search all processes"
            leftIconName: "search"
            showClearButton: true
        }

        Item {
            width: parent.width
            height: 104
            visible: root.pending > 0

            DankSpinner {
                anchors.centerIn: parent
                size: 32
            }
        }

        StyledText {
            width: parent.width
            visible: root.pending === 0 && root.candidates.length === 0
            text: search.text ? "No untracked process matches" : "No untracked windows open. Start the game, or search for its process."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            topPadding: Theme.spacingXS
        }

        Repeater {
            model: root.pending > 0 ? [] : root.candidates

            delegate: StyledRect {
                id: candidateRow
                required property var modelData
                readonly property bool selected: processField.text === modelData.name
                width: parent.width
                height: 52
                radius: Theme.cornerRadius
                color: selected ? Theme.withAlpha(Theme.primary, 0.15) : candidateMouse.containsMouse ? Theme.withAlpha(Theme.surfaceText, 0.06) : "transparent"

                DankIcon {
                    id: candidateIcon
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    name: candidateRow.selected ? "check_circle" : candidateRow.modelData.title ? "web_asset" : "memory"
                    size: Theme.iconSize
                    color: candidateRow.selected ? Theme.primary : Theme.surfaceVariantText
                }

                Column {
                    anchors.left: candidateIcon.right
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacingM
                    anchors.rightMargin: Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    StyledText {
                        width: parent.width
                        text: candidateRow.modelData.title || candidateRow.modelData.name
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: Theme.surfaceText
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    StyledText {
                        width: parent.width
                        text: candidateRow.modelData.path || candidateRow.modelData.name
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        elide: Text.ElideMiddle
                        wrapMode: Text.NoWrap
                    }
                }

                MouseArea {
                    id: candidateMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.select(candidateRow.modelData)
                }
            }
        }
    }

    SectionCard {
        width: parent.width
        title: "Details"

        Column {
            width: parent.width
            spacing: Theme.spacingM
            topPadding: Theme.spacingXS

            DankTextField {
                id: processField
                width: parent.width
                placeholderText: "Process name, e.g. game.exe"
                leftIconName: "memory"
                onTextEdited: root.selectedPath = ""
                onAccepted: root.add()
            }

            DankTextField {
                id: nameField
                width: parent.width
                placeholderText: "Display name, used for posters"
                leftIconName: "sports_esports"
                onAccepted: root.add()
            }

            Item {
                width: parent.width
                height: addButton.height

                StyledText {
                    anchors.left: parent.left
                    anchors.right: addButton.left
                    anchors.rightMargin: Theme.spacingM
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Tracked whenever a process with this exact name runs."
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankButton {
                    id: addButton
                    anchors.right: parent.right
                    text: "Track"
                    iconName: "add"
                    enabled: (root.tracker?.connected ?? false) && processField.text.trim() !== ""
                    onClicked: root.add()
                }
            }
        }
    }
}
