import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "cod4-server-browser"
    displayText: "CoD4 Server Browser"

    StyledText {
        width: parent.width
        text: "CoD4 Server Browser Settings"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Configure your Call of Duty 4 server browser plugin."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    // Targets queried for status; overrides the built-in server list when set.
    StringSetting {
        settingKey: "apiEndpoint"
        label: "Server Targets"
        description: "Space or comma separated host[:port] list to query. Defaults to the built-in server list when empty."
        placeholder: "e.g. 91.223.128.106:28965 promod.example.com"
        defaultValue: ""
    }

    ToggleSetting {
        settingKey: "autoRefresh"
        label: "Auto Refresh"
        description: "Periodically query servers while the popout is open."
        defaultValue: true
    }

    SliderSetting {
        settingKey: "refreshInterval"
        label: "Refresh Interval"
        description: "Seconds between automatic refreshes while the popout is open."
        defaultValue: 1
        minimum: 1
        maximum: 600
        unit: "s"
    }

    StringSetting {
        settingKey: "defaultFilter"
        label: "Default Filter Query"
        description: "Initial search string applied to the server list when opening the popup."
        placeholder: "e.g. promod, hardcore, eu"
        defaultValue: ""
    }
}
