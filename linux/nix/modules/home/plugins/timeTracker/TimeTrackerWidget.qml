import QtQuick
import qs.Common
import qs.Widgets
import qs.Services
import qs.Modules.Plugins
import "components"
import "utils.js" as Utils

PluginComponent {
    id: root

    readonly property var tracker: PluginService.pluginDaemonInstances[pluginId] ?? null
    readonly property bool connected: tracker?.connected ?? false
    readonly property string pillText: {
        if (!connected)
            return "";
        if (tracker.tracking)
            return `${tracker.currentName} · ${tracker.paused ? "Paused" : Utils.fmtMinutes(tracker.sessionMinutes)}`;
        return tracker.todayTotal > 0 ? Utils.fmtMinutes(tracker.todayTotal) : "";
    }
    readonly property string shortText: !connected ? "" : tracker.tracking ? (tracker.paused ? "II" : Utils.fmtMinutes(tracker.sessionMinutes)) : tracker.todayTotal > 0 ? Utils.fmtMinutes(tracker.todayTotal) : ""

    popoutWidth: 420
    popoutHeight: 600

    ccWidgetIcon: tracker?.stateIcon ?? "timer_off"
    ccWidgetPrimaryText: "Time Tracker"
    ccWidgetSecondaryText: !connected ? "Offline" : tracker.paused ? "Paused" : tracker.tracking ? tracker.currentName : "Today " + Utils.fmtMinutes(tracker.todayTotal)
    ccWidgetIsActive: connected && !tracker.paused
    onCcWidgetToggled: tracker?.togglePause()

    pillRightClickAction: () => tracker?.togglePause()

    horizontalBarPill: Component {
        Item {
            implicitWidth: pillRow.implicitWidth
            implicitHeight: root.widgetThickness

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.MiddleButton
                onClicked: root.tracker?.openWindow()
            }

            Row {
                id: pillRow
                anchors.centerIn: parent
                spacing: Theme.spacingXS

                DankIcon {
                    name: root.tracker?.stateIcon ?? "timer_off"
                    filled: root.tracker?.tracking ?? false
                    size: Theme.barIconSize(root.barThickness)
                    color: root.tracker?.tracking ? root.tracker.stateColor : Theme.widgetInactiveIconColor
                    anchors.verticalCenter: parent.verticalCenter
                }

                StyledText {
                    visible: text !== ""
                    text: root.pillText
                    font.pixelSize: Theme.barTextSize(root.barThickness, undefined, root.barConfig?.maximizeWidgetText)
                    color: Theme.widgetTextColor
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    verticalBarPill: Component {
        Item {
            implicitWidth: root.widgetThickness
            implicitHeight: pillCol.implicitHeight + Theme.spacingS

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.MiddleButton
                onClicked: root.tracker?.openWindow()
            }

            Column {
                id: pillCol
                anchors.centerIn: parent
                spacing: Theme.spacingXS

                DankIcon {
                    name: root.tracker?.stateIcon ?? "timer_off"
                    filled: root.tracker?.tracking ?? false
                    size: Theme.barIconSize(root.barThickness)
                    color: root.tracker?.tracking ? root.tracker.stateColor : Theme.widgetInactiveIconColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                StyledText {
                    visible: text !== ""
                    text: root.shortText
                    font.pixelSize: Theme.barTextSize(root.barThickness, undefined, root.barConfig?.maximizeWidgetText)
                    color: Theme.widgetTextColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            id: popRoot

            Connections {
                target: root.tracker
                function onSelectedAppIdChanged() {
                    popRoot.closePopout?.();
                }
            }

            Item {
                width: parent.width
                height: root.popoutHeight - Theme.spacingXL

                PosterBackdrop {
                    x: -Theme.spacingS
                    y: -Theme.spacingS
                    width: parent.width + Theme.spacingS * 2
                    height: Theme.spacingS + header.height + (details.visible ? details.height : 0) + hero.height + Theme.spacingL
                    path: root.tracker?.posterFor(root.tracker.heroStat?.app) ?? ""
                }

                Column {
                    anchors.fill: parent

                    Item {
                        id: header
                        width: parent.width
                        height: 40

                        StyledText {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spacingS
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Time Tracker"
                            font.pixelSize: Theme.fontSizeLarge + 4
                            font.weight: Font.Bold
                            color: Theme.surfaceText
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.spacingXS

                            DankActionButton {
                                iconName: "open_in_full"
                                tooltipText: "Open Time Tracker"
                                onClicked: {
                                    popRoot.closePopout?.();
                                    root.tracker?.openWindow();
                                }
                            }

                            DankActionButton {
                                iconName: "refresh"
                                tooltipText: "Refresh"
                                onClicked: root.tracker?.refresh()
                            }

                            DankActionButton {
                                iconName: "close"
                                onClicked: popRoot.closePopout?.()
                            }
                        }
                    }

                    StyledText {
                        id: details
                        width: parent.width
                        visible: !root.connected
                        leftPadding: Theme.spacingS
                        bottomPadding: Theme.spacingS
                        text: `Not connected to ${root.tracker?.host ?? "localhost"}:${root.tracker?.port ?? "6754"}`
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.surfaceVariantText
                    }

                    DankFlickable {
                        width: parent.width
                        height: parent.height - header.height - (details.visible ? details.height : 0)
                        clip: true
                        contentHeight: content.implicitHeight

                        Column {
                            id: content
                            width: parent.width
                            spacing: Theme.spacingM

                            HeroCard {
                                id: hero
                                width: parent.width
                                tracker: root.tracker
                                showBackdrop: false
                            }

                            TileRow {
                                width: parent.width
                                spacing: Theme.spacingS
                                tiles: [
                                    {
                                        "icon": "today",
                                        "label": "Today",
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
                                    }
                                ]
                            }

                            WeekSummary {
                                width: parent.width
                                spacing: Theme.spacingM
                                tracker: root.tracker
                            }
                        }
                    }
                }
            }
        }
    }
}
