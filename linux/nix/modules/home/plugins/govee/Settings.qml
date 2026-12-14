import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    pluginId: "govee"

    StringSetting {
        settingKey: "extraIps"
        label: "Extra device IPs"
        description: "Comma separated, for devices outside the local /24 subnet"
        placeholder: "10.0.1.20, 10.0.1.21"
    }

    StringSetting {
        settingKey: "names"
        label: "Device names"
        description: "ip=name pairs, comma separated"
        placeholder: "10.0.0.245=Desk strip, 10.0.0.254=Lamp"
    }

    SelectionSetting {
        settingKey: "pollInterval"
        label: "Status refresh"
        description: "While the popout is open, status refreshes every 2 s"
        options: [
            { label: "5 s", value: "5" },
            { label: "10 s", value: "10" },
            { label: "30 s", value: "30" }
        ]
        defaultValue: "10"
    }
}
