import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "ampPower"

    StringSetting { settingKey: "sinks"; label: "Outputs"; description: "Comma separated sink names (partial match)"; placeholder: "SPDIF, Speaker"; defaultValue: "SPDIF, Speaker" }
    SliderSetting { settingKey: "threshold"; label: "Audible from"; description: "Peak level that counts as sound"; defaultValue: -60; minimum: -90; maximum: -20; unit: "dB" }
    StringSetting { settingKey: "keepOnApps"; label: "Keep on for apps"; description: "Comma separated app names that keep the amp on while they have an audio stream"; placeholder: "TeamSpeak"; defaultValue: "TeamSpeak" }
    SliderSetting { settingKey: "minSoundMs"; label: "Sound for at least"; description: "Ignore shorter sounds like notifications"; defaultValue: 800; minimum: 0; maximum: 5000; unit: "ms" }
    SliderSetting { settingKey: "idleSeconds"; label: "Turn off after"; description: "Seconds of silence before switching off"; defaultValue: 30; minimum: 1; maximum: 600; unit: "s" }
    StringSetting { settingKey: "plug"; label: "Tasmota plug"; description: "Power-metering plug the amp is connected to"; placeholder: "http://10.0.0.246"; defaultValue: "http://10.0.0.246" }
    StringSetting { settingKey: "onWatts"; label: "On above (W)"; description: "Power draw that means the amp is on"; placeholder: "0.3"; defaultValue: "0.3" }
    StringSetting { settingKey: "command"; label: "Toggle command"; description: "Shell command that sends the IR power toggle. Empty uses broadlink_cli with the bundled sound.powerswitch"; defaultValue: "" }
}
