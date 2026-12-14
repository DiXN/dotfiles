import QtQuick
import qs.Common
import qs.Services
import qs.Modules.Plugins

PluginComponent {
    id: root

    property var popoutService: null
    property int applied: 0
    property int candidate: 0
    property int count: 0
    property bool sensorMissing: false
    property bool applying: false
    property string sent: ""
    property bool writeFailed: false
    readonly property string helper: Qt.resolvedUrl("msilight").toString().replace("file://", "")

    function num(key, def) {
        const v = Number(pluginData?.[key]);
        return isNaN(v) ? def : v;
    }

    function col(key, def) {
        return String(pluginData?.[key] || def).replace("#", "").slice(-6).toUpperCase();
    }

    readonly property var thresholds: [num("warmTemp", 57), num("hotTemp", 63), num("criticalTemp", 70)]
    readonly property var colors: [col("normalColor", "#FFFFFF"), col("warmColor", "#FFFF00"), col("hotColor", "#FF6600"), col("criticalColor", "#FF0000")]
    readonly property string mode: pluginData?.mode ?? "temperature"
    readonly property string target: mode === "off" ? "000000 0" : mode === "fixed" ? colors[0] + " " + num("brightness", 50) : applied === 4 ? colors[0] + " " + num("mediaBrightness", 10) : colors[applied] + " " + num("brightness", 50)

    onTargetChanged: if (sent) apply()

    function apply() {
        if (applying || target === sent)
            return;
        applying = true;
        sent = target;
        const [color, brightness] = target.split(" ");
        Proc.runCommand("rgbTemp.apply", ["sh", "-c", "\"$0\" \"$1\" \"$2\" 2>&1", helper, color, brightness], (out, code) => {
            applying = false;
            if (code !== 0) {
                if (!writeFailed)
                    ToastService?.showError("RGB Temperature: " + out.trim());
                writeFailed = true;
                sent = "";
                return;
            }
            writeFailed = false;
            apply();
        }, 0, undefined, root);
    }

    function levelFor(temp) {
        const level = thresholds.filter(t => temp >= t).length;
        if (level < applied && applied < 4 && temp >= thresholds[applied - 1] - num("hysteresis", 2))
            return applied;
        return level;
    }

    readonly property var dimProcesses: String(pluginData?.dimProcesses ?? "jellyfin").split(",").map(p => p.trim()).filter(p => p)

    function tick() {
        if (mode !== "temperature")
            return apply();
        Proc.runCommand("rgbTemp.poll", ["sh", "-c",
            "for f in /sys/class/hwmon/hwmon*/temp*_label; do [ \"$(cat $f)\" = Tccd1 ] && cat ${f%_label}_input && break; done; for p; do pgrep -- \"$p\" >/dev/null && echo J && break; done", "sh"].concat(dimProcesses),
            (stdout, exitCode) => {
                const lines = stdout.trim().split("\n");
                const temp = Math.floor(parseInt(lines[0]) / 1000);
                const media = lines.includes("J");
                if (isNaN(temp) && !media) {
                    if (!sensorMissing)
                        ToastService?.showError("RGB Temperature: Tccd1 sensor not found");
                    sensorMissing = true;
                    return;
                }
                sensorMissing = false;
                const next = media ? 4 : levelFor(temp);
                if (!sent) {
                    candidate = applied = next;
                    apply();
                    return;
                }
                count = next === candidate ? count + 1 : 1;
                candidate = next;
                if (candidate !== applied && count >= num("stableReadings", 3))
                    applied = candidate;
            }, undefined, undefined, root);
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.tick()
    }
}
