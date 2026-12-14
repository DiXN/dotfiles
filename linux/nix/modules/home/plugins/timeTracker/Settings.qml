import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "timeTracker"

    StringSetting {
        settingKey: "host"
        label: "Host"
        description: "Machine running the time_tracker daemon"
        placeholder: "localhost"
        defaultValue: "localhost"
    }

    StringSetting {
        settingKey: "port"
        label: "WebSocket port"
        placeholder: "6754"
        defaultValue: "6754"
    }

    StringSetting {
        settingKey: "rawgApiKey"
        label: "RAWG API key"
        description: "Used to download missing game posters into ~/Documents (shared with the Flutter GUI). Leave empty to use /run/secrets/rawg_api_key."
        placeholder: "RAWG key"
    }
}
