import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Common
import qs.Services
import qs.Modules.Plugins

PluginComponent {
    id: root

    property var popoutService: null
    property bool ampOn: pluginService?.loadPluginState(pluginId, "ampOn", false) ?? false
    property bool sending: false
    property bool mismatch: false
    property real settleUntil: 0
    property string lastError: ""
    property real lastHeard: 0
    property real lastBeep: 0
    property real streakStart: 0
    readonly property var sinks: String(pluginData?.sinks ?? "SPDIF, Speaker").split(",").map(s => s.trim()).filter(s => s)
    readonly property string command: pluginData?.command || "broadlink_cli --type 0x5216 --host 10.0.0.67 --mac e8165606dfc5 --send @" + Qt.resolvedUrl("sound.powerswitch").toString().replace("file://", "")
    readonly property string plug: pluginData?.plug || "http://10.0.0.246"
    readonly property int idleMs: Number(pluginData?.idleSeconds ?? 30) * 1000
    readonly property var watched: Pipewire.nodes.values.filter(n => n.isSink && sinks.some(m => n.name.includes(m)))
    readonly property bool active: sinks.some(m => (Pipewire.defaultAudioSink?.name ?? "").includes(m))

    readonly property var keepApps: String(pluginData?.keepOnApps ?? "TeamSpeak").split(",").map(s => s.trim()).filter(s => s)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink)
    readonly property bool keepOn: active && streams.some(n => keepApps.some(a => String(n.properties["application.name"] ?? "").includes(a)))

    onKeepOnChanged: {
        lastHeard = Date.now();
        update();
    }
    onActiveChanged: update()

    PwObjectTracker {
        objects: root.watched.concat(root.streams)
    }

    function warn(msg) {
        if (msg !== lastError)
            ToastService?.showError("Amp Power: " + msg);
        lastError = msg;
    }

    function setOn(on) {
        ampOn = on;
        pluginService?.savePluginState(pluginId, "ampOn", on);
    }

    function update() {
        const want = keepOn || (active && Date.now() - lastHeard < idleMs);
        if (sending || Date.now() < settleUntil || want === ampOn)
            return;
        sending = true;
        Proc.runCommand("ampPower.send", ["sh", "-c", command + " 2>&1"], (out, code) => {
            sending = false;
            if (code !== 0)
                return warn(out.trim());
            setOn(want);
            mismatch = false;
            settleUntil = Date.now() + 15000;
        }, 0, 10000);
    }

    function poll() {
        Proc.runCommand("ampPower.plug", ["curl", "-sf", "-m", "2", plug + "/cm?cmnd=Status%208"], out => {
            let on;
            try {
                on = JSON.parse(out).StatusSNS.ENERGY.Power > Number(pluginData?.onWatts ?? 0.3);
            } catch (e) {
                warn("power plug unreachable at " + plug + ", using saved state");
                return update();
            }
            lastError = "";
            if (on === ampOn) {
                settleUntil = 0;
                mismatch = false;
            } else if (Date.now() >= settleUntil) {
                if (mismatch) {
                    setOn(on);
                    if (on)
                        lastHeard = Date.now();
                }
                mismatch = !mismatch;
            }
            update();
        }, 0, 3000);
    }

    function heard(sink) {
        if (!active || watched.find(n => n.name === sink)?.audio?.muted)
            return;
        const now = Date.now();
        if (now - lastBeep > 1000)
            streakStart = now;
        lastBeep = now;
        if (ampOn || now - streakStart >= Number(pluginData?.minSoundMs ?? 800)) {
            lastHeard = now;
            update();
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    Process {
        id: watcher
        command: [Qt.resolvedUrl("ampwatch").toString().replace("file://", ""), String(root.pluginData?.threshold ?? -60)].concat(root.sinks)
        running: true
        onCommandChanged: {
            running = false;
            restartTimer.restart();
        }
        onRunningChanged: if (!running) restartTimer.start()
        stdout: SplitParser {
            onRead: line => root.heard(line)
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: watcher.running = true
    }
}
