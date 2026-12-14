import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "rgbTemp"

    SelectionSetting {
        settingKey: "mode"
        label: "Mode"
        description: "Fixed uses the normal color and brightness"
        options: [
            { label: "Temperature", value: "temperature" },
            { label: "Fixed", value: "fixed" },
            { label: "Off", value: "off" }
        ]
        defaultValue: "temperature"
    }

    SliderSetting { settingKey: "warmTemp"; label: "Warm from"; defaultValue: 57; minimum: 30; maximum: 100; unit: "°C" }
    SliderSetting { settingKey: "hotTemp"; label: "Hot from"; defaultValue: 63; minimum: 30; maximum: 100; unit: "°C" }
    SliderSetting { settingKey: "criticalTemp"; label: "Critical from"; defaultValue: 70; minimum: 30; maximum: 100; unit: "°C" }
    SliderSetting { settingKey: "hysteresis"; label: "Hysteresis"; description: "Drop this far below a threshold before switching down"; defaultValue: 2; minimum: 0; maximum: 10; unit: "°C" }
    SliderSetting { settingKey: "stableReadings"; label: "Readings before switching"; description: "Consecutive 1 s readings in a new level"; defaultValue: 3; minimum: 1; maximum: 10 }
    ColorSetting { settingKey: "normalColor"; label: "Normal color"; defaultValue: "#FFFFFF" }
    ColorSetting { settingKey: "warmColor"; label: "Warm color"; defaultValue: "#FFFF00" }
    ColorSetting { settingKey: "hotColor"; label: "Hot color"; defaultValue: "#FF6600" }
    ColorSetting { settingKey: "criticalColor"; label: "Critical color"; defaultValue: "#FF0000" }
    SliderSetting { settingKey: "brightness"; label: "Brightness"; defaultValue: 50; minimum: 0; maximum: 100; unit: "%" }
    StringSetting { settingKey: "dimProcesses"; label: "Dim while running"; description: "Comma separated process names (partial match)"; placeholder: "jellyfin, mpv"; defaultValue: "jellyfin" }
    SliderSetting { settingKey: "mediaBrightness"; label: "Dimmed brightness"; defaultValue: 10; minimum: 0; maximum: 100; unit: "%" }
}
