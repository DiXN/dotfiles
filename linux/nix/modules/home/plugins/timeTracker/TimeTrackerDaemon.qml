import QtQuick
import QtWebSockets
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "utils.js" as Utils

PluginComponent {
    id: root

    readonly property string host: pluginData.host || "localhost"
    readonly property string port: pluginData.port || "6754"
    readonly property string rawgApiKey: pluginData.rawgApiKey || rawgKeyFile.text().trim()
    readonly property string posterDir: Quickshell.env("HOME") + "/Documents"

    readonly property bool connected: socket.status === WebSocket.Open
    property var status: ({})
    property var stats: []
    property var timeline: []
    property var checkpoints: []
    property var runningProcesses: []
    property int selectedAppId: -1
    property var posters: ({})
    property var posterMisses: ({})
    property var posterQueue: []

    readonly property bool tracking: connected && !!status.is_tracking
    readonly property bool paused: connected && !!status.is_paused
    readonly property int sessionMinutes: status.current_session_duration || 0
    readonly property string sessionStart: (status.session_start_time || "").slice(11, 16)

    readonly property string stateIcon: !connected ? "timer_off" : paused ? "pause_circle" : tracking ? "play_circle" : "stop_circle"
    readonly property string stateLabel: !connected ? "Offline" : paused ? "Paused" : tracking ? "Tracking" : "Idle"
    readonly property color stateColor: !connected ? Theme.surfaceVariantText : paused ? Theme.warning : tracking ? Theme.success : Theme.surfaceVariantText

    readonly property var games: stats.slice().sort((a, b) => b.week_duration - a.week_duration || b.total_duration - a.total_duration)
    readonly property var appsById: {
        const out = {};
        for (const s of stats)
            out[s.app.id] = s;
        return out;
    }
    readonly property var checkpointsById: {
        const out = {};
        for (const c of checkpoints)
            out[c.id] = c;
        return out;
    }
    readonly property int todayTotal: Utils.sum(stats, "today_duration")
    readonly property int weekTotal: Utils.sum(stats, "week_duration")
    readonly property int monthTotal: Utils.sum(stats, "month_duration")
    readonly property int maxWeek: games.length ? games[0].week_duration : 0
    readonly property int maxTotal: Math.max(0, ...stats.map(s => s.total_duration))
    readonly property var lastPlayed: {
        const out = {};
        for (const row of timeline)
            if (!(row.app_id in out))
                out[row.app_id] = row.date;
        return out;
    }
    readonly property var heroStat: {
        if (tracking)
            return stats.find(s => s.app.name === status.current_app) ?? null;
        return timeline.length ? appsById[timeline[0].app_id] ?? null : null;
    }

    readonly property string currentName: tracking ? Utils.displayName(heroStat?.app) || status.current_app || "" : ""

    function send(type, payload) {
        if (socket.status === WebSocket.Open)
            socket.sendTextMessage(JSON.stringify({
                "type": type,
                "payload": JSON.stringify(payload ?? {})
            }));
    }

    function refresh() {
        send("get_statistics");
        send("get_timeline");
        send("get_checkpoints");
    }

    function openApp(appId) {
        selectedAppId = -1;
        selectedAppId = appId;
        openWindow();
    }

    function createCheckpoint(appId, name, description, validFrom, color) {
        send("create_checkpoint", {
            "app_id": appId,
            "name": name,
            "description": description || null,
            "valid_from": validFrom,
            "color": color
        });
        send("get_checkpoints");
    }

    function setCheckpointActive(checkpoint, active) {
        send("set_active_checkpoint", {
            "checkpoint_id": checkpoint.id,
            "app_id": checkpoint.app_id,
            "is_active": active
        });
        refresh();
    }

    function updateApp(appId, fields) {
        const oldPoster = posterFor(appsById[appId]?.app);
        if (fields.product_name && oldPoster && !posterFor(fields))
            setPoster(fields, oldPoster.split("?")[0]);
        send("update_app", Object.assign({
            "app_id": appId
        }, fields));
        refresh();
    }

    function setDay(appId, date, minutes) {
        send("set_timeline_entry", {
            "app_id": appId,
            "date": date,
            "duration": minutes
        });
        refresh();
    }

    function deleteCheckpoint(checkpoint) {
        send("delete_checkpoint", {
            "checkpoint_id": checkpoint.id,
            "app_id": checkpoint.app_id
        });
        refresh();
    }

    function setPaused(value) {
        send("tracking_command", {
            "action": value ? "pause" : "resume"
        });
    }

    function togglePause() {
        setPaused(!paused);
    }

    function addProcess(name, path, productName) {
        if (name.trim())
            send("add_process", {
                "process_name": name.trim(),
                "path": path || name.trim(),
                "product_name": productName ?? ""
            });
    }

    function fetchRunningProcesses() {
        send("get_running_processes", {});
    }

    function deleteProcess(name) {
        send("delete_process", {
            "process_name": name
        });
    }

    function windowOnOtherWorkspace() {
        const w = NiriService.windows.find(w => w.app_id === "com.danklinux.dms" && w.title === "Time Tracker");
        return !!w && String(w.workspace_id) !== String(NiriService.focusedWorkspaceId);
    }

    function openWindow() {
        windowLoader.active = true;
        if (windowLoader.item.visible && windowOnOtherWorkspace())
            windowLoader.item.visible = false;
        windowLoader.item.visible = true;
    }

    function toggleWindow() {
        if (windowLoader.item?.visible && !windowOnOtherWorkspace())
            windowLoader.item.visible = false;
        else
            openWindow();
    }

    function posterFor(app) {
        const name = Utils.displayName(app);
        return name ? posters[Utils.posterKey(name)] ?? "" : "";
    }

    function rowsFor(appId) {
        return timeline.filter(r => r.app_id === appId);
    }

    function checkpointsFor(appId) {
        return checkpoints.filter(c => c.app_id === appId);
    }

    function handleMessage(text) {
        const msg = JSON.parse(text);
        const p = msg.payload ? JSON.parse(msg.payload) : {};
        switch (msg.type) {
        case "tracking_status":
        case "tracking_status_update":
            status = p.status;
            refreshTimer.restart();
            break;
        case "statistics_data":
            stats = p.statistics;
            queueMissingPosters();
            break;
        case "timeline_data":
            timeline = p.timeline;
            break;
        case "checkpoints_list":
            checkpoints = p.checkpoints;
            break;
        case "running_processes":
            runningProcesses = p.processes;
            break;
        case "apps_list":
            refreshTimer.restart();
            break;
        case "success":
            if (p.message.startsWith("Successfully added") || p.message.startsWith("Successfully deleted"))
                ToastService?.showInfo("Time Tracker: " + p.message);
            break;
        case "error":
            ToastService?.showError("Time Tracker: " + p.message);
            break;
        }
    }

    function scanPosters() {
        Proc.runCommand("timeTracker.posterScan", ["find", posterDir, "-maxdepth", "1", "-name", "poster_image_*.jpg"], (out, code) => {
            const found = {};
            for (const path of out.split("\n").filter(Boolean))
                found[path.slice(path.lastIndexOf("/poster_image_") + 14, -4)] = path;
            posters = found;
            queueMissingPosters();
        });
    }

    function queueMissingPosters() {
        const idle = posterQueue.length === 0;
        const queue = posterQueue.slice();
        for (const s of stats) {
            const name = Utils.displayName(s.app);
            const key = Utils.posterKey(name);
            if (key && !posters[key] && !posterMisses[key] && !queue.some(q => q.key === key))
                queue.push({
                    "key": key,
                    "name": name
                });
        }
        posterQueue = queue;
        if (idle)
            fetchNextPoster();
    }

    function finishPoster(key, path) {
        if (path)
            posters = Object.assign({}, posters, {
                [key]: path
            });
        else
            posterMisses[key] = true;
        posterQueue = posterQueue.slice(1);
        fetchNextPoster();
    }

    function fetchNextPoster() {
        const next = posterQueue[0];
        if (!next || !rawgApiKey)
            return;
        searchPosters(next.name, 1, results => {
            if (!results.length)
                return finishPoster(next.key, "");
            const path = `${posterDir}/poster_image_${next.key}.jpg`;
            Proc.runCommand("timeTracker.poster." + next.key, ["curl", "-sfL", "-o", path, results[0].url], (out, code) => finishPoster(next.key, code === 0 ? path : ""));
        });
    }

    function searchPosters(query, pageSize, callback) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let results = [];
            try {
                results = JSON.parse(xhr.responseText).results ?? [];
            } catch (e) {}
            callback(results.filter(r => r.background_image).map(r => ({
                        "name": r.name,
                        "released": r.released ?? "",
                        "url": r.background_image
                    })));
        };
        xhr.open("GET", `https://api.rawg.io/api/games?key=${rawgApiKey}&search=${encodeURIComponent(query)}&page_size=${pageSize}`);
        xhr.send();
    }

    function setPoster(app, source) {
        const key = Utils.posterKey(Utils.displayName(app));
        const path = `${posterDir}/poster_image_${key}.jpg`;
        const file = source.replace(/^file:\/\//, "").replace(/^~/, Quickshell.env("HOME"));
        const cmd = /^https?:/.test(source) ? ["curl", "-sfL", "-o", path, source] : ["cp", file, path];
        Proc.runCommand("timeTracker.setPoster." + key, cmd, (out, code) => {
            if (code !== 0)
                return ToastService?.showError("Time Tracker: could not set poster");
            delete posterMisses[key];
            posters = Object.assign({}, posters, {
                [key]: `${path}?v=${Date.now()}`
            });
        });
    }

    Component.onCompleted: scanPosters()

    FileView {
        id: rawgKeyFile
        path: "/run/secrets/rawg_api_key"
    }

    WebSocket {
        id: socket
        url: `ws://${root.host}:${root.port}`
        active: true
        onStatusChanged: {
            if (socket.status === WebSocket.Open) {
                reconnectTimer.stop();
                root.send("subscribe", {
                    "topics": ["tracking_status", "apps"]
                });
                root.refresh();
            } else if (socket.status === WebSocket.Error || socket.status === WebSocket.Closed) {
                reconnectTimer.start();
            }
        }
        onTextMessageReceived: message => root.handleMessage(message)
    }

    Timer {
        id: reconnectTimer
        interval: 5000
        onTriggered: {
            socket.active = false;
            socket.active = true;
        }
    }

    Timer {
        id: refreshTimer
        interval: 2000
        onTriggered: root.refresh()
    }

    LazyLoader {
        id: windowLoader

        TrackerWindow {
            tracker: root
        }
    }

    IpcHandler {
        target: "timeTracker"

        function open(): void {
            root.openWindow();
        }

        function app(name: string): void {
            const q = name.toLowerCase();
            const s = root.stats.find(s => s.app.name.toLowerCase() === q || Utils.displayName(s.app).toLowerCase().includes(q));
            if (s)
                root.openApp(s.app.id);
        }

        function toggle(): void {
            root.toggleWindow();
        }

        function togglePause(): void {
            root.togglePause();
        }

        function pause(): void {
            root.setPaused(true);
        }

        function resume(): void {
            root.setPaused(false);
        }

        function status(): string {
            return JSON.stringify(root.status);
        }
    }
}
