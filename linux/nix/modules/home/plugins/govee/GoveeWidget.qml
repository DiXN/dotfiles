import QtQuick
import "Govee"
import qs.Common
import qs.Widgets
import qs.Services
import qs.Modules.Plugins

PluginComponent {
    id: root

    property var popoutService: null

    popoutWidth: 400
    popoutHeight: 520

    readonly property string extraIps: pluginData.extraIps || ""
    readonly property int pollInterval: parseInt(pluginData.pollInterval || "10")
    readonly property var names: {
        const out = {};
        for (const pair of (pluginData.names || "").split(",")) {
            const [ip, ...rest] = pair.split("=");
            if (ip.trim() && rest.length)
                out[ip.trim()] = rest.join("=").trim();
        }
        return out;
    }

    property var devices: ({})
    readonly property var deviceList: Object.values(devices).sort((a, b) => a.ip.localeCompare(b.ip, undefined, {
            "numeric": true
        }))
    property var ips: []
    property var lastCommand: ({})
    property bool popoutOpen: false
    readonly property int onCount: deviceList.filter(d => d.on).length
    readonly property bool anyOn: onCount > 0

    readonly property var swatches: ["#ffffff", "#ff3b30", "#ff9500", "#ffcc00", "#34c759", "#00c7be", "#007aff", "#af52de", "#ff2d55"]

    ccWidgetIcon: anyOn ? "lightbulb" : "light_off"
    ccWidgetPrimaryText: "Govee"
    ccWidgetSecondaryText: deviceList.length === 0 ? "No devices" : onCount + " of " + deviceList.length + " on"
    ccWidgetIsActive: anyOn
    onCcWidgetToggled: setAll(!anyOn)

    pillRightClickAction: () => setAll(!anyOn)

    function displayName(d) {
        return names[d.ip] || d.sku;
    }

    function update(ip, patch) {
        const next = Object.assign({}, devices);
        next[ip] = Object.assign({
            "ip": ip,
            "sku": "",
            "device": "",
            "on": false,
            "brightness": 0,
            "r": 0,
            "g": 0,
            "b": 0,
            "kelvin": 0
        }, next[ip], patch);
        devices = next;
        if (!ips.includes(ip))
            ips = deviceList.map(d => d.ip);
    }

    function touched(ip) {
        lastCommand[ip] = Date.now();
        settleTimer.restart();
    }

    function refreshStatus() {
        for (const ip in devices)
            client.status(ip);
    }

    function scan() {
        client.scan(extraIps);
    }

    function setPower(ip, on) {
        client.turn(ip, on);
        update(ip, {
            "on": on
        });
        touched(ip);
    }

    function setAll(on) {
        for (const ip in devices)
            setPower(ip, on);
    }

    function setBrightness(ip, value) {
        client.setBrightness(ip, value);
        update(ip, {
            "on": true,
            "brightness": value
        });
        touched(ip);
    }

    function setColorTemp(ip, kelvin) {
        client.setColorTemp(ip, kelvin);
        update(ip, {
            "on": true,
            "kelvin": kelvin,
            "r": 0,
            "g": 0,
            "b": 0
        });
        touched(ip);
    }

    function setColor(ip, c) {
        const [r, g, b] = [c.r, c.g, c.b].map(v => Math.round(v * 255));
        client.setColor(ip, r, g, b);
        update(ip, {
            "on": true,
            "r": r,
            "g": g,
            "b": b,
            "kelvin": 0
        });
        touched(ip);
    }

    function pickColor(d) {
        const picker = PopoutService.colorPickerModal;
        if (!picker)
            return;
        picker.selectedColor = d.r || d.g || d.b ? Qt.rgba(d.r / 255, d.g / 255, d.b / 255, 1) : Theme.primary;
        picker.pickerTitle = displayName(d);
        picker.onColorSelectedCallback = c => setColor(d.ip, c);
        picker.show();
    }

    function lightColor(d) {
        if (!d.on)
            return Theme.surfaceVariantText;
        if (d.r || d.g || d.b)
            return Qt.rgba(d.r / 255, d.g / 255, d.b / 255, 1);
        return Theme.primary;
    }

    Component.onCompleted: {
        for (const d of PluginService.loadPluginState(pluginId, "devices", []) ?? [])
            update(d.ip, {
                "sku": d.sku,
                "device": d.device
            });
        refreshStatus();
        scan();
    }

    GoveeClient {
        id: client

        onDeviceFound: (ip, sku, device) => {
            const saved = PluginService.loadPluginState(root.pluginId, "devices", []);
            const known = saved.some(d => d.ip === ip && d.device === device);
            root.update(ip, {
                "sku": sku,
                "device": device
            });
            client.status(ip);
            if (!known)
                PluginService.savePluginState(root.pluginId, "devices", root.deviceList.map(d => ({
                                "ip": d.ip,
                                "sku": d.sku,
                                "device": d.device
                            })));
        }
        onStatusReceived: (ip, on, brightness, r, g, b, kelvin) => {
            if (Date.now() - (root.lastCommand[ip] ?? 0) < 1000)
                return;
            root.update(ip, {
                "on": on,
                "brightness": brightness,
                "r": r,
                "g": g,
                "b": b,
                "kelvin": kelvin
            });
        }
        onFailed: message => ToastService?.showError("Govee: " + message)
    }

    Timer {
        interval: root.popoutOpen ? 2000 : root.pollInterval * 1000
        running: true
        repeat: true
        onTriggered: root.refreshStatus()
    }

    Timer {
        id: settleTimer
        interval: 1200
        onTriggered: root.refreshStatus()
    }

    horizontalBarPill: Component {
        Item {
            implicitWidth: pillRow.implicitWidth
            implicitHeight: root.widgetThickness

            Row {
                id: pillRow
                anchors.centerIn: parent
                spacing: Theme.spacingXS

                DankIcon {
                    name: root.anyOn ? "lightbulb" : "light_off"
                    filled: root.anyOn
                    size: Theme.barIconSize(root.barThickness)
                    color: root.anyOn ? Theme.primary : Theme.widgetInactiveIconColor
                    anchors.verticalCenter: parent.verticalCenter
                }

                StyledText {
                    visible: root.deviceList.length > 1 && root.anyOn
                    text: root.onCount
                    font.pixelSize: Theme.barTextSize(root.barThickness, undefined, root.barConfig?.maximizeWidgetText)
                    color: Theme.widgetTextColor
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    verticalBarPill: Component {
        Item {
            implicitWidth: root.widgetThickness
            implicitHeight: pillCol.implicitHeight + Theme.spacingS

            Column {
                id: pillCol
                anchors.centerIn: parent
                spacing: Theme.spacingXS

                DankIcon {
                    name: root.anyOn ? "lightbulb" : "light_off"
                    filled: root.anyOn
                    size: Theme.barIconSize(root.barThickness)
                    color: root.anyOn ? Theme.primary : Theme.widgetInactiveIconColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                StyledText {
                    visible: root.deviceList.length > 1 && root.anyOn
                    text: root.onCount
                    font.pixelSize: Theme.barTextSize(root.barThickness, undefined, root.barConfig?.maximizeWidgetText)
                    color: Theme.widgetTextColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            id: popRoot

            headerText: "Govee"
            detailsText: root.ccWidgetSecondaryText
            showCloseButton: true

            headerActions: Component {
                Row {
                    spacing: Theme.spacingXS

                    DankActionButton {
                        iconName: root.anyOn ? "light_off" : "lightbulb"
                        tooltipText: root.anyOn ? "All off" : "All on"
                        onClicked: root.setAll(!root.anyOn)
                    }

                    DankActionButton {
                        iconName: "refresh"
                        tooltipText: "Rescan"
                        onClicked: root.scan()
                    }
                }
            }

            Connections {
                target: popRoot.parentPopout
                function onShouldBeVisibleChanged() {
                    root.popoutOpen = popRoot.parentPopout?.shouldBeVisible ?? false;
                    if (root.popoutOpen)
                        root.scan();
                }
            }

            Item {
                width: parent.width
                height: 90
                visible: root.deviceList.length === 0

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.spacingS

                    DankIcon {
                        name: "search"
                        size: Theme.iconSizeLarge
                        color: Theme.surfaceVariantText
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    StyledText {
                        text: "Searching for Govee devices…"
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.surfaceVariantText
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            DankFlickable {
                width: parent.width
                height: root.popoutHeight - popRoot.headerHeight - popRoot.detailsHeight - Theme.spacingXL
                visible: root.deviceList.length > 0
                clip: true
                contentHeight: cards.implicitHeight

                Column {
                    id: cards
                    width: parent.width
                    spacing: Theme.spacingS

                    Repeater {
                        model: root.ips

                        delegate: StyledRect {
                            id: card
                            required property string modelData
                            readonly property var dev: root.devices[modelData]

                            onDevChanged: {
                                if (!brightnessSlider.isDragging)
                                    brightnessSlider.value = dev.brightness;
                                if (!kelvinSlider.isDragging && dev.kelvin)
                                    kelvinSlider.value = dev.kelvin;
                            }

                            width: cards.width
                            height: cardCol.implicitHeight + Theme.spacingM * 2
                            radius: Theme.cornerRadius
                            color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.6)

                            Column {
                                id: cardCol
                                anchors.fill: parent
                                anchors.margins: Theme.spacingM
                                spacing: Theme.spacingS

                                Item {
                                    width: parent.width
                                    height: 40

                                    DankIcon {
                                        id: bulb
                                        name: card.dev.on ? "lightbulb" : "light_off"
                                        filled: card.dev.on
                                        size: Theme.iconSize
                                        color: root.lightColor(card.dev)
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Column {
                                        anchors.left: bulb.right
                                        anchors.leftMargin: Theme.spacingM
                                        anchors.right: toggle.left
                                        anchors.verticalCenter: parent.verticalCenter

                                        StyledText {
                                            width: parent.width
                                            text: root.displayName(card.dev)
                                            font.pixelSize: Theme.fontSizeMedium
                                            font.weight: Font.Medium
                                            color: Theme.surfaceText
                                            elide: Text.ElideRight
                                        }

                                        StyledText {
                                            width: parent.width
                                            text: card.dev.sku + " · " + card.dev.ip
                                            font.pixelSize: Theme.fontSizeSmall
                                            color: Theme.surfaceVariantText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    DankToggle {
                                        id: toggle
                                        checked: card.dev.on
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        onToggled: checked => root.setPower(card.dev.ip, checked)
                                    }
                                }

                                DankSlider {
                                    id: brightnessSlider
                                    width: parent.width
                                    minimum: 1
                                    maximum: 100
                                    value: card.dev.brightness
                                    leftIcon: "brightness_low"
                                    rightIcon: "brightness_high"
                                    onSliderValueChanged: v => brightnessDebounce.restart()

                                    Timer {
                                        id: brightnessDebounce
                                        interval: 150
                                        onTriggered: root.setBrightness(card.dev.ip, brightnessSlider.value)
                                    }
                                }

                                DankSlider {
                                    id: kelvinSlider
                                    width: parent.width
                                    minimum: 2000
                                    maximum: 9000
                                    step: 100
                                    unit: "K"
                                    value: card.dev.kelvin || 4000
                                    leftIcon: "wb_incandescent"
                                    rightIcon: "wb_sunny"
                                    onSliderValueChanged: v => kelvinDebounce.restart()

                                    Timer {
                                        id: kelvinDebounce
                                        interval: 150
                                        onTriggered: root.setColorTemp(card.dev.ip, kelvinSlider.value)
                                    }
                                }

                                Row {
                                    spacing: Theme.spacingS
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    Repeater {
                                        model: root.swatches

                                        delegate: Rectangle {
                                            required property string modelData
                                            readonly property color swatch: modelData
                                            readonly property bool isWhite: modelData === "#ffffff"
                                            readonly property bool selected: card.dev.on && (isWhite ? !(card.dev.r || card.dev.g || card.dev.b) : Qt.colorEqual(root.lightColor(card.dev), swatch))

                                            width: 28
                                            height: 28
                                            radius: 14
                                            color: swatch
                                            border.width: 2
                                            border.color: selected ? Theme.primary : isWhite ? Theme.outline : "transparent"

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: parent.isWhite ? root.setColorTemp(card.dev.ip, kelvinSlider.value) : root.setColor(card.dev.ip, parent.swatch)
                                            }
                                        }
                                    }

                                    Rectangle {
                                        readonly property bool custom: card.dev.on && (card.dev.r || card.dev.g || card.dev.b) && !root.swatches.some(s => Qt.colorEqual(s, root.lightColor(card.dev)))

                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: custom ? root.lightColor(card.dev) : Theme.surfaceContainerHighest
                                        border.width: 2
                                        border.color: custom ? Theme.surfaceText : "transparent"

                                        DankIcon {
                                            anchors.centerIn: parent
                                            name: "colorize"
                                            size: Theme.iconSizeSmall
                                            color: parent.custom ? Theme.withAlpha("black", 0.6) : Theme.surfaceText
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.pickColor(card.dev)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
