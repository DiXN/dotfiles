import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "components"
import "pages"

DankFloatingWindow {
    id: root

    property var tracker: null
    readonly property var detailStat: tracker?.appsById[tracker.selectedAppId] ?? null

    objectName: "timeTrackerWindow"
    title: "Time Tracker"
    minimumSize: Qt.size(820, 560)
    implicitWidth: 1100
    implicitHeight: 760
    visible: false
    onClosed: visible = false

    PosterBackdrop {
        width: parent.width
        height: 420
        radius: 0
        strength: 0.4
        path: root.tracker?.posterFor((root.detailStat ?? root.tracker.heroStat)?.app) ?? ""
    }

    FocusScope {
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        focus: true
        Keys.onEscapePressed: {
            if (root.detailStat)
                root.tracker.selectedAppId = -1;
            else
                root.visible = false;
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spacingM

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingM

                DankActionButton {
                    visible: !!root.detailStat
                    iconName: "arrow_back"
                    tooltipText: "Back"
                    onClicked: root.tracker.selectedAppId = -1
                }

                DankIcon {
                    name: "timer"
                    size: Theme.iconSizeLarge
                    color: Theme.primary
                }

                StyledText {
                    text: "Time Tracker"
                    font.pixelSize: Theme.fontSizeXLarge + 4
                    font.weight: Font.Bold
                    color: Theme.surfaceText
                }

                StatusChip {
                    tracker: root.tracker
                }

                Item {
                    Layout.fillWidth: true
                }

                DankActionButton {
                    visible: root.tracker?.connected ?? false
                    iconName: root.tracker?.paused ? "play_arrow" : "pause"
                    tooltipText: root.tracker?.paused ? "Resume tracking" : "Pause tracking"
                    onClicked: root.tracker.togglePause()
                }

                DankActionButton {
                    iconName: "refresh"
                    tooltipText: "Refresh"
                    onClicked: root.tracker?.refresh()
                }

                DankActionButton {
                    iconName: "close"
                    tooltipText: "Close"
                    onClicked: root.visible = false
                }
            }

            DankTabBar {
                id: tabs
                Layout.fillWidth: true
                model: [
                    {
                        "text": "Dashboard",
                        "icon": "dashboard"
                    },
                    {
                        "text": "Library",
                        "icon": "sports_esports"
                    },
                    {
                        "text": "Timeline",
                        "icon": "history"
                    },
                    {
                        "text": "Analytics",
                        "icon": "bar_chart"
                    }
                ]
                onTabClicked: index => {
                    currentIndex = index;
                    root.tracker.selectedAppId = -1;
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: Theme.spacingM
                currentIndex: root.detailStat ? 4 : tabs.currentIndex

                DashboardPage {
                    tracker: root.tracker
                }

                LibraryPage {
                    tracker: root.tracker
                }

                TimelinePage {
                    tracker: root.tracker
                }

                AnalyticsPage {
                    tracker: root.tracker
                }

                AppDetailPage {
                    tracker: root.tracker
                }
            }
        }
    }
}
