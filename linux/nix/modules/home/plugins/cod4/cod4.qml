import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "Cod4"
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    property string displayText: pluginData.displayText || "CoD4 Launcher"

    // Settings (settings.qml, via pluginData):
    // - apiEndpoint: space/comma-separated list of host[:port] targets to query
    // - autoRefresh: refresh while the popout is open
    // - refreshInterval: refresh interval (seconds)
    // - defaultFilter: initial filter string applied to the list
    property string apiEndpoint: pluginData.apiEndpoint || ""
    property bool autoRefresh: pluginData.autoRefresh !== undefined ? pluginData.autoRefresh : true
    property int refreshInterval: pluginData.refreshInterval || 1
    property string defaultFilter: pluginData.defaultFilter || ""

    // Server list shown before the first query completes; also the fallback
    // target list when no apiEndpoint is configured.
    // Each entry: { name, address, port, map, game, players, maxPlayers, ping, online }
    property var servers: (pluginData.servers || [
        {
            "name": "COD @ kaluga.org | Public #3 | Ranked",
            "address": "91.223.128.106",
            "port": 28965,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        },
        {
            "name": "eBc|Promod S&D - Round: 0/20",
            "address": "explicitbouncers.com",
            "port": 28950,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        },
        {
            "name": "[UP] PromodLive S&D 1",
            "address": "united-promod.com",
            "port": 28960,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        },
        {
            "name": "[UP] PromodLive S&D 2",
            "address": "united-promod.com",
            "port": 28961,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        },
        {
            "name": "",
            "address": "178.208.177.10",
            "port": 28960,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        },
        {
            "name": "COD@Fanat Team| Public #3|",
            "address": "217.149.19.220",
            "port": 28965,
            "map": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        }
    ])

    property string searchQuery: ""
    property string sortField: "players"
    property bool sortAscending: false
    property string showMode: "all"
    property string showGame: "all"
    property var gameOptions: ["All"]
    property bool refreshInFlight: false
    property int pendingResponses: 0
    property var dispatchQueue: []

    signal serverSelected(var server)

    ListModel {
        id: serverListModel
    }

    function normalizeServer(s) {
        return {
            "name": s.name || "",
            "address": s.address || "",
            "port": s.port !== undefined ? s.port : 28960,
            "map": s.map || "",
            "game": s.game || s.gamename || "",
            "players": s.players !== undefined ? s.players : 0,
            "maxPlayers": s.maxPlayers !== undefined ? s.maxPlayers : 0,
            "ping": s.ping !== undefined ? s.ping : -1,
            "online": s.online === undefined ? false : !!s.online
        }
    }

    function gameMark(game) {
        if (!game || game === "Call of Duty 4")
            return "cod4.svg"
        return ""
    }

    function knownGames() {
        var seen = {}
        var out = []
        for (var i = 0; i < servers.length; ++i) {
            var g = servers[i].game || ""
            if (g.length && !seen[g]) {
                seen[g] = true
                out.push(g)
            }
        }
        out.sort((a, b) => String(a).localeCompare(String(b)))
        return out
    }

    function refreshGameOptions() {
        gameOptions = ["All"].concat(knownGames())
    }

    function rebuildModelFromServers() {
        serverListModel.clear()
        if (!servers || !servers.length)
            return

        for (var i = 0; i < servers.length; ++i)
            serverListModel.append(normalizeServer(servers[i]))
    }

    function matchesFilter(server) {
        if (showGame !== "all" && (server.game || "") !== showGame)
            return false
        if (showMode === "online" && !server.online)
            return false
        if (showMode === "open" && (!server.online || server.players >= server.maxPlayers))
            return false
        if (showMode === "active" && (!server.online || server.players === 0))
            return false
        if (!searchQuery || searchQuery.length === 0)
            return true

        var q = searchQuery.toLowerCase()

        function contains(value) {
            return String(value).toLowerCase().indexOf(q) !== -1
        }

        return contains(server.name)
            || contains(server.address)
            || contains(server.port)
            || contains(server.map)
            || contains(server.game)
            || contains(server.players + "/" + server.maxPlayers)
            || (!server.online ? "offline".indexOf(q) !== -1 : "online".indexOf(q) !== -1)
    }

    function buildTargets() {
        if (apiEndpoint && apiEndpoint.trim().length > 0) {
            return apiEndpoint.split(/[,\s]+/).filter(function (t) {
                return t.length > 0
            })
        }

        var targets = []
        for (var i = 0; i < servers.length; ++i) {
            var s = servers[i]
            if (s.address)
                targets.push(s.address + ":" + (s.port !== undefined ? s.port : 28960))
        }
        return targets
    }

    function refreshServers() {
        if (refreshInFlight)
            return

        var targets = buildTargets()
        if (targets.length === 0) {
            console.warn("[cod4] no targets configured; skipping refresh")
            return
        }

        refreshInFlight = true
        pendingResponses = targets.length
        dispatchQueue = targets.slice()
        dispatchTimer.interval = Math.max(1, Math.min(25, Math.floor(root.refreshInterval * 1000 / targets.length)))
        dispatchTimer.start()
        refreshWatchdog.interval = targets.length * dispatchTimer.interval + 1500
        refreshWatchdog.restart()
    }

    function dispatchNext() {
        if (dispatchQueue.length === 0) {
            dispatchTimer.stop()
            return
        }
        var target = dispatchQueue.shift()
        var sep = target.lastIndexOf(":")
        var host = sep === -1 ? target : target.substring(0, sep)
        var port = sep === -1 ? 28960 : parseInt(target.substring(sep + 1), 10)
        querier.query(host, port)
    }

    function saveServers() {
        PluginService.savePluginState(pluginId, "lastServers", servers.map(s => ({
            "name": s.name,
            "address": s.address,
            "port": s.port,
            "map": s.map,
            "game": s.game,
            "players": s.players,
            "maxPlayers": s.maxPlayers,
            "ping": s.ping,
            "online": s.online
        })))
    }

    function parseStatus(host, port, ok, ping, payload) {
        var offline = {
            "name": host + ":" + port,
            "address": host,
            "port": port,
            "map": "",
            "game": "",
            "players": 0,
            "maxPlayers": 0,
            "ping": -1,
            "online": false
        }
        if (!ok)
            return offline

        var lines = String(payload).split("\n")
        if (lines.length < 2 || lines[0].indexOf("statusResponse") === -1)
            return offline

        var parts = lines[1].split("\\")
        if (parts.length > 0 && parts[0] === "")
            parts = parts.slice(1)
        var info = {}
        for (var i = 0; i + 1 < parts.length; i += 2) {
            if (parts[i].length > 0)
                info[parts[i]] = parts[i + 1]
        }

        var maxPlayers = parseInt(info.sv_maxclients || info.maxclients || "0", 10)
        if (isNaN(maxPlayers))
            maxPlayers = 0
        var players = 0
        for (var j = 2; j < lines.length; ++j) {
            var chunks = lines[j].trim().split(" ")
            if (chunks.length >= 2 && !isNaN(parseInt(chunks[0], 10)) && !isNaN(parseInt(chunks[1], 10)))
                players += 1
        }
        if (maxPlayers === 0)
            maxPlayers = players

        return {
            "name": String(info.sv_hostname || (host + ":" + port)).replace(/\^\d/g, ""),
            "address": host,
            "port": port,
            "map": info.mapname || info.map || "",
            "game": info.gamename || "",
            "players": players,
            "maxPlayers": maxPlayers,
            "ping": ping,
            "online": true
        }
    }

    // Upsert one streamed result; keeps the previous snapshot visible while
    // fresh data streams in, then persists the list for instant restore.
    function applyServerResult(result) {
        var entry = normalizeServer(result)
        var key = entry.address + ":" + entry.port

        for (var i = 0; i < servers.length; ++i) {
            if ((servers[i].address + ":" + servers[i].port) === key) {
                if (!entry.game && servers[i].game)
                    entry.game = servers[i].game
                servers[i] = entry
                serverListModel.set(i, entry)
                return
            }
        }
        servers.push(entry)
        serverListModel.append(entry)
    }

    function sortAndRebuild() {
        var dir = sortAscending ? 1 : -1
        if (sortField === "ping")
            servers.sort((a, b) => (b.online - a.online) || dir * (a.ping - b.ping))
        else if (sortField === "name")
            servers.sort((a, b) => dir * String(a.name).localeCompare(String(b.name)))
        else
            servers.sort((a, b) => (b.online - a.online) || dir * (a.players - b.players) || dir * (a.ping - b.ping))
        rebuildModelFromServers()
        refreshGameOptions()
    }

    onSortFieldChanged: sortAndRebuild()
    onSortAscendingChanged: sortAndRebuild()
    onDefaultFilterChanged: {
        if (defaultFilter && defaultFilter.length > 0)
            searchQuery = defaultFilter
    }
    Component.onCompleted: {
        var saved = PluginService.loadPluginState(pluginId, "lastServers", null)
        if (saved && saved.length)
            servers = saved.map(s => {
                var entry = normalizeServer(s)
                entry.online = false
                return entry
            })
        sortAndRebuild()
        if (defaultFilter && defaultFilter.length > 0)
            searchQuery = defaultFilter
    }

    Cod4Querier {
        id: querier

        onResponse: (host, port, ok, ping, payload) => {
            root.applyServerResult(root.parseStatus(host, port, ok, ping, payload))
            if (root.pendingResponses > 0)
                root.pendingResponses -= 1
            if (root.pendingResponses === 0) {
                root.refreshInFlight = false
                dispatchTimer.stop()
                root.dispatchQueue = []
                root.saveServers()
                root.sortAndRebuild()
                refreshWatchdog.stop()
            }
        }
    }

    Timer {
        id: dispatchTimer
        repeat: true
        onTriggered: root.dispatchNext()
    }

    Timer {
        id: refreshWatchdog
        interval: 1500
        onTriggered: {
            dispatchTimer.stop()
            root.dispatchQueue = []
            root.saveServers()
            root.sortAndRebuild()
            root.refreshInFlight = false
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS

            Image {
                source: "cod4.svg"
                width: 24
                height: 24
            }

            StyledText {
                text: root.displayText
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            DankIcon {
                name: "launch"
                size: Theme.iconSize
                color: Theme.primary
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.displayText
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // Popout: CoD4 server browser UI
    popoutContent: Component {
        PopoutComponent {
            id: cod4Popout

            headerText: "CoD4 Launcher"
            showCloseButton: true

            headerActions: Row {
                spacing: Theme.spacingXS

                DankActionButton {
                    id: gameButton
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "videogame_asset"
                    iconColor: root.showGame === "all" ? Theme.surfaceText : Theme.primary
                    tooltipText: "Game: " + (root.showGame === "all" ? "All" : root.showGame)
                    onClicked: gameDropdown.openDropdownMenu()
                }

                DankActionButton {
                    id: sortButton
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "sort"
                    tooltipText: "Sort: " + (root.sortField === "ping" ? "Ping" : (root.sortField === "name" ? "Name" : "Players")) + ", " + (root.sortAscending ? "ascending" : "descending")
                    onClicked: sortDropdown.openDropdownMenu()
                }

                DankActionButton {
                    id: filterButton
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "filter_list"
                    iconColor: root.showMode === "all" ? Theme.surfaceText : Theme.primary
                    tooltipText: "Show: " + (root.showMode === "online" ? "Online" : (root.showMode === "open" ? "Open" : (root.showMode === "active" ? "Active" : "All")))
                    onClicked: showDropdown.openDropdownMenu()
                }

                DankDropdown {
                    id: sortDropdown
                    showTrigger: false
                    popupAnchorItem: sortButton
                    popupWidth: 140
                    currentValue: root.sortField === "ping" ? "Ping" : (root.sortField === "name" ? "Name" : "Players")
                    options: ["Players", "Ping", "Name"]
                    optionIcons: {
                        var icons = ["", "", ""]
                        icons[root.sortField === "ping" ? 1 : (root.sortField === "name" ? 2 : 0)] = root.sortAscending ? "arrow_upward" : "arrow_downward"
                        return icons
                    }
                    onValueChanged: value => {
                        var field = value === "Ping" ? "ping" : (value === "Name" ? "name" : "players")
                        if (field === root.sortField)
                            root.sortAscending = !root.sortAscending
                        else {
                            root.sortField = field
                            root.sortAscending = field !== "players"
                        }
                    }
                }

                DankDropdown {
                    id: showDropdown
                    showTrigger: false
                    popupAnchorItem: filterButton
                    popupWidth: 130
                    alignPopupRight: true
                    currentValue: root.showMode === "online" ? "Online" : (root.showMode === "open" ? "Open" : (root.showMode === "active" ? "Active" : "All"))
                    options: ["All", "Online", "Open", "Active"]
                    onValueChanged: value => {
                        root.showMode = value.toLowerCase()
                    }
                }

                DankDropdown {
                    id: gameDropdown
                    showTrigger: false
                    popupAnchorItem: gameButton
                    popupWidth: 200
                    alignPopupRight: true
                    currentValue: root.showGame === "all" ? "All" : root.showGame
                    options: root.gameOptions
                    onValueChanged: value => {
                        root.showGame = value === "All" ? "all" : value
                    }
                }
            }

            Item {
                id: contentArea
                width: parent.width
                focus: true
                implicitHeight: root.popoutHeight
                                 - cod4Popout.headerHeight
                                 - cod4Popout.detailsHeight
                                 - Theme.spacingXL

                ColumnLayout {
                    id: layout
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingS

                    DankTextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Search by name, IP, map, game, players, or status..."
                        leftIconName: "search"
                        showClearButton: true
                        text: root.searchQuery
                        onTextEdited: root.searchQuery = text
                    }

                    // Scrollable server list
                    ListView {
                        id: serverListView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: serverListModel
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: true

                        delegate: Item {
                            id: serverDelegate
                            width: serverListView.width
                            height: visible ? 72 : 0

                            required property string name
                            required property string address
                            required property int port
                            required property string map
                            required property string game
                            required property int players
                            required property int maxPlayers
                            required property int ping
                            required property bool online
                            readonly property string addressPort: address + ":" + port

                            visible: root.matchesFilter({
                                "name": name,
                                "address": address,
                                "port": port,
                                "map": map,
                                "game": game,
                                "players": players,
                                "maxPlayers": maxPlayers,
                                "ping": ping,
                                "online": online
                            })

                            Rectangle {
                                id: bg
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                    bottom: parent.bottom
                                    leftMargin: 0
                                    rightMargin: 0
                                    topMargin: Theme.spacingXS
                                    bottomMargin: Theme.spacingXS
                                }
                                radius: Theme.cornerRadiusSmall
                                color: serverMouseArea.containsMouse
                                       ? Qt.lighter(Theme.surfaceContainerHigh, 1.1)
                                       : Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: online ? Theme.success : Theme.tempDanger
                                clip: true

                                Image {
                                    source: root.gameMark(game)
                                    width: 15
                                    height: 15
                                    anchors.top: parent.top
                                    anchors.topMargin: 5
                                    anchors.right: parent.right
                                    anchors.rightMargin: 6
                                    fillMode: Image.PreserveAspectFit
                                    opacity: 0.9
                                    visible: root.gameMark(game).length > 0
                                }
                            }

                            RowLayout {
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: Theme.spacingS
                                    rightMargin: Theme.spacingS
                                }
                                spacing: Theme.spacingS

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        text: name.length ? name : addressPort
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Medium
                                        wrapMode: Text.NoWrap
                                        maximumLineCount: 1
                                        elide: Text.ElideRight
                                        color: online ? Theme.surfaceText : Theme.surfaceVariantText
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        text: {
                                            var parts = [addressPort]
                                            if (map.length)
                                                parts.push(map)
                                            return parts.join("  •  ")
                                        }
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * 0.85)
                                        wrapMode: Text.NoWrap
                                        maximumLineCount: 1
                                        color: Theme.surfaceVariantText
                                        elide: Text.ElideRight
                                    }
                                }

                                RowLayout {
                                    id: statsRow
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    StyledText {
                                        Layout.preferredWidth: 44
                                        text: players + "/" + maxPlayers
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                        wrapMode: Text.NoWrap
                                        maximumLineCount: 1
                                        color: !online || maxPlayers <= 0 ? Theme.surfaceVariantText
                                                : (players >= maxPlayers ? Theme.tempDanger
                                                    : (maxPlayers - players <= 2 ? Theme.warning : Theme.success))
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideNone
                                    }

                                    StyledText {
                                        Layout.preferredWidth: 52
                                        text: ping >= 0 ? (ping + " ms") : "-"
                                        font.pixelSize: Theme.fontSizeSmall
                                        wrapMode: Text.NoWrap
                                        maximumLineCount: 1
                                        color: ping < 0 ? Theme.surfaceVariantText
                                                : (ping <= 50 ? Theme.success
                                                    : (ping <= 100 ? Theme.warning : Theme.error))
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideNone
                                    }
                                }
                            }

                            MouseArea {
                                id: serverMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                onClicked: {
                                    var connectCmd = "/connect " + addressPort
                                    Quickshell.execDetached(["dms", "cl", "copy", connectCmd])
                                    ToastService.showInfo("Copied \"" + connectCmd + "\"")

                                    root.serverSelected({
                                        "name": name,
                                        "address": address,
                                        "port": port,
                                        "map": map,
                                        "game": game,
                                        "players": players,
                                        "maxPlayers": maxPlayers,
                                        "ping": ping,
                                        "online": online
                                    })

                                    if (cod4Popout.closePopout)
                                        cod4Popout.closePopout()
                                }
                            }
                        }
                    }
                }
            }

            // parentPopout (the PluginPopout/DankPopout instance) is injected by
            // the plugin host; shouldBeVisible is the real open/close state.
            // On the first open the content is created while shouldBeVisible is
            // already true, so no change signal fires — refresh on injection.
            readonly property var popout: parentPopout

            function focusSearch() {
                focusRetryTimer.attempts = 0
                focusRetryTimer.start()
            }

            Timer {
                id: focusRetryTimer
                interval: 100
                repeat: true
                property int attempts: 0
                onTriggered: {
                    if (!cod4Popout.popout || !cod4Popout.popout.shouldBeVisible || searchField.getActiveFocus() || attempts >= 15) {
                        stop()
                        return
                    }
                    attempts += 1
                    contentArea.forceActiveFocus()
                    searchField.forceActiveFocus()
                }
            }

            onPopoutChanged: {
                if (popout && popout.shouldBeVisible) {
                    root.refreshServers()
                    cod4Popout.focusSearch()
                }
            }

            Component.onCompleted: {
                if (popout && popout.shouldBeVisible) {
                    root.refreshServers()
                    cod4Popout.focusSearch()
                }
            }

            Connections {
                target: cod4Popout.popout
                function onShouldBeVisibleChanged() {
                    if (cod4Popout.popout && cod4Popout.popout.shouldBeVisible) {
                        root.refreshServers()
                        cod4Popout.focusSearch()
                    }
                }
            }

            Timer {
                id: autoRefreshTimer
                interval: Math.max(1, root.refreshInterval) * 1000
                repeat: true
                running: root.autoRefresh && cod4Popout.popout && cod4Popout.popout.shouldBeVisible

                onTriggered: root.refreshServers()
            }
        }
    }

    popoutWidth: 420
    popoutHeight: 520
}
