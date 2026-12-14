import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Services
import qs.Modules.Plugins

PluginComponent {
    id: root

    // Control Center Widget Properties
    ccWidgetIcon: "monitor"
    ccWidgetPrimaryText: "Displays"
    ccWidgetSecondaryText: "Switch monitor focus"
    ccWidgetIsActive: false
    
    // This connects the detail view to the widget
    ccDetailContent: monitorListComponent
    ccDetailHeight: 400 

    Component {
        id: monitorListComponent

        Item {
            anchors.fill: parent

            // Use a simple property for the model data instead of ListModel
            property var monitorList: []
            readonly property bool isMango: CompositorService.isMango

            function outputCommand(action, name, arg) {
                if (isMango) {
                    var marker = '"$XDG_RUNTIME_DIR/mango-output-on-' + name + '"';
                    switch (action) {
                    case "off": return ["sh", "-c", "rm -f " + marker + "; wlr-randr --output " + name + " --off"];
                    case "on": return ["sh", "-c", "touch " + marker + " && wlr-randr --output " + name + " --on && sleep 0.5 && mmsg dispatch focusmon," + name];
                    default: return ["wlr-randr", "--output", name, "--" + action, String(arg)];
                    }
                }
                if (action === "on")
                    return ["sh", "-c", "niri msg output " + name + " on && sleep 0.5 && niri msg action focus-monitor " + name];
                return arg === undefined ? ["niri", "msg", "output", name, action] : ["niri", "msg", "output", name, action, String(arg)];
            }

            function runOutputCommand(action, name, arg) {
                focusProcess.command = outputCommand(action, name, arg);
                focusProcess.running = true;
            }

            function fromWlrRandr(outputs) {
                return outputs.map(function(o) {
                    var current = o.modes.find(function(m) { return m.current; });
                    return {
                        "name": o.name,
                        "current_mode": o.enabled && current ? o.modes.indexOf(current) : null,
                        "logical": { "scale": o.scale || 1 },
                        "modes": o.modes.map(function(m) {
                            return { "width": m.width, "height": m.height, "refresh_rate": Math.round(m.refresh * 1000) };
                        })
                    };
                });
            }

            Process {
                id: niriProcess
                command: isMango ? ["wlr-randr", "--json"] : ["niri", "msg", "--json", "outputs"]
                
                stdout: StdioCollector {
                    onStreamFinished: {
                        if (!text || text.length === 0) return;

                        try {
                            var outputs = JSON.parse(text);
                            if (isMango) outputs = fromWlrRandr(outputs);
                            if (outputs.Ok) outputs = outputs.Ok; 
                            
                            var newMonitors = [];
                            
                            for (var key in outputs) {
                                var monitor = outputs[key];
                                var name = monitor.name || key; 
                                var isActive = monitor.current_mode !== null;
                                var currentRes = ""; 
                                var shortRes = "";
                                var currentScale = "1.00";

                                if (isActive && monitor.logical && monitor.logical.scale) {
                                    currentScale = monitor.logical.scale.toFixed(2);
                                }

                                var modesList = [];
                                if (monitor.modes) {
                                    // Get current resolution if monitor is active
                                    if (isActive && monitor.modes[monitor.current_mode]) {
                                        var cm = monitor.modes[monitor.current_mode];
                                        currentRes = cm.width + "x" + cm.height + "@" + (cm.refresh_rate / 1000).toFixed(2) + "Hz";
                                        shortRes = cm.width + "x" + cm.height + "@" + (cm.refresh_rate / 1000).toFixed(0) + "Hz";
                                    }

                                    for (var i = 0; i < monitor.modes.length; i++) {
                                        var m = monitor.modes[i];
                                        var modeStr = m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3);
                                        modesList.push({
                                            "text": modeStr,
                                            "width": m.width,
                                            "height": m.height,
                                            "refresh": (m.refresh_rate / 1000).toFixed(3)
                                        });
                                    }
                                }
                                
                                var uniqueModes = [];
                                var seenModes = {};
                                for (var j = 0; j < modesList.length; j++) {
                                    if (!seenModes[modesList[j].text]) {
                                        uniqueModes.push(modesList[j]);
                                        seenModes[modesList[j].text] = true;
                                    }
                                }

                                newMonitors.push({
                                    "name": name,
                                    "active": isActive,
                                    "modes": uniqueModes,
                                    "currentResolution": currentRes,
                                    "shortResolution": shortRes,
                                    "currentScale": currentScale
                                });
                            }

                            newMonitors.sort(function(a, b) {
                                return a.name.localeCompare(b.name);
                            });
                            
                            // Update the model property
                            monitorList = newMonitors;

                        } catch (e) {
                            console.error("Failed to parse outputs: " + e);
                        }
                    }
                }
            }

            Process {
                id: focusProcess
                command: ["true"]
                onExited: {
                    niriProcess.running = true;
                }
            }

            Component.onCompleted: {
                niriProcess.running = true;
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Appearance.spacing.normal
                spacing: Appearance.spacing.normal

                StyledText {
                    text: "Select Monitor"
                    font.bold: true
                    font.pixelSize: Appearance.fontSize.large
                    Layout.alignment: Qt.AlignHCenter
                    color: Theme.surfaceText
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: Appearance.spacing.large
                    clip: true
                    model: monitorList // Use the property directly
                    spacing: Appearance.spacing.normal

                    delegate: Rectangle {
                        id: delegateRoot
                        width: ListView.view.width
                        height: 48
                        radius: Appearance.rounding.normal
                        color: mouseArea.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh
                        
                        // Access data via modelData
                        readonly property var currentMonitor: modelData

                        // Main Click Area (Background)
                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (currentMonitor.active) {
                                    runOutputCommand("off", currentMonitor.name);
                                } else {
                                    // if (currentMonitor.name === "DP-2") {
                                    //     focusProcess.command = ["sh", "-c", "niri msg output DP-2 on && niri msg output DP-2 mode \"3840x2160@100.000\" && niri msg output DP-2 scale 1.75"];
                                    //     // focusProcess.command = ["sh", "-c", "niri msg output DP-2 on && niri msg output DP-2 mode \"3840x2160@100.000\" && sleep 10 && niri msg output DP-2 modeline \"1097.25  3840 3888 3920 4000  2160 2163 2168 2287 +hsync -vsync\" && niri msg output DP-2 scale 1.33"];
                                    // } else {
                                    //     focusProcess.command = ["sh", "-c", "niri msg output " + currentMonitor.name + " on && sleep 0.5 && niri msg action focus-monitor " + currentMonitor.name];
                                    // }

                                    runOutputCommand("on", currentMonitor.name);
                                }
                            }
                        }

                        // Left-aligned Content (Monitor Name)
                        RowLayout {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Appearance.spacing.normal
                            spacing: Appearance.spacing.normal
                            z: 1

                            DankIcon {
                                name: "monitor"
                                size: Appearance.fontSize.large
                                color: currentMonitor.active ? Theme.primary : Theme.surfaceVariantText
                            }

                            StyledText {
                                text: currentMonitor.name
                                font.pixelSize: Appearance.fontSize.normal
                                color: currentMonitor.active ? Theme.surfaceText : Theme.surfaceVariantText
                            }
                            

                        }

                        // Right-aligned Options Button
                        RowLayout {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: Appearance.spacing.normal
                            z: 2 // Ensure it's above everything

                            // Scale Chip
                            Rectangle {
                                visible: currentMonitor.active
                                width: scaleRow.implicitWidth + (Appearance.spacing.normal * 2)
                                height: 32
                                radius: Appearance.rounding.small
                                color: scaleMouseArea.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                                
                                RowLayout {
                                    id: scaleRow
                                    anchors.centerIn: parent
                                    spacing: Appearance.spacing.small
                                    
                                    DankIcon {
                                        name: "zoom_in"
                                        size: Appearance.fontSize.small
                                        color: Theme.surfaceText
                                    }
                                    
                                    StyledText {
                                        text: currentMonitor.currentScale + "x"
                                        font.pixelSize: Appearance.fontSize.small
                                        color: Theme.surfaceText
                                    }
                                }

                                MouseArea {
                                    id: scaleMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: scaleMenu.open()
                                }

                                Menu {
                                    id: scaleMenu
                                    title: "Scale"
                                    height: Math.min(implicitHeight, 350)

                                    y: parent.height + Appearance.spacing.small
                                    x: parent.width - width

                                    background: Rectangle {
                                        implicitWidth: 200
                                        implicitHeight: 40
                                        color: Theme.surfaceContainer
                                        border.color: Theme.outline
                                        border.width: 1
                                        radius: Appearance.rounding.small
                                    }

                                    Instantiator {
                                        model: [1.0, 1.25, 1.5, 1.75, 2.0, 2.25, 2.5, 2.75, 3.0]

                                        delegate: MenuItem {
                                            id: scaleMenuItemInstance
                                            text: modelData.toFixed(2)

                                            contentItem: StyledText {
                                                text: scaleMenuItemInstance.text
                                                font.pixelSize: Appearance.fontSize.normal
                                                color: scaleMenuItemInstance.highlighted ? Theme.onPrimary : Theme.surfaceText
                                                horizontalAlignment: Text.AlignLeft
                                                verticalAlignment: Text.AlignVCenter
                                                leftPadding: Appearance.spacing.normal
                                                rightPadding: Appearance.spacing.normal
                                            }

                                            background: Rectangle {
                                                implicitWidth: 200
                                                implicitHeight: 40
                                                color: scaleMenuItemInstance.highlighted ? Theme.primary : "transparent"
                                                radius: Appearance.rounding.small
                                            }

                                            onTriggered: {
                                                runOutputCommand("scale", currentMonitor.name, modelData);
                                            }
                                        }

                                        onObjectAdded: (index, object) => scaleMenu.insertItem(index, object)
                                        onObjectRemoved: (index, object) => scaleMenu.removeItem(object)
                                    }
                                }
                            }

                            // Resolution Chip
                            Rectangle {
                                visible: currentMonitor.active
                                width: resRow.implicitWidth + (Appearance.spacing.normal * 2)
                                height: 32
                                radius: Appearance.rounding.small
                                color: resMouseArea.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                                
                                RowLayout {
                                    id: resRow
                                    anchors.centerIn: parent
                                    spacing: Appearance.spacing.small
                                    
                                    DankIcon {
                                        name: "aspect_ratio"
                                        size: Appearance.fontSize.small
                                        color: Theme.surfaceText
                                    }
                                    
                                    StyledText {
                                        text: currentMonitor.currentResolution
                                        font.pixelSize: Appearance.fontSize.small
                                        color: Theme.surfaceText
                                    }
                                }

                                MouseArea {
                                    id: resMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: resolutionMenu.open()
                                }

                                Menu {
                                    id: resolutionMenu
                                    title: "Resolutions"
                                    height: Math.min(implicitHeight, 350)

                                    y: parent.height + Appearance.spacing.small
                                    x: parent.width - width
                                    
                                    background: Rectangle {
                                        implicitWidth: 200
                                        implicitHeight: 40
                                        color: Theme.surfaceContainer
                                        border.color: Theme.outline
                                        border.width: 1
                                        radius: Appearance.rounding.small
                                    }

                                    Instantiator {
                                        model: currentMonitor.modes
                                        
                                        delegate: MenuItem {
                                            id: menuItemInstance
                                            text: modelData.text
                                            
                                            contentItem: StyledText {
                                                text: menuItemInstance.text
                                                font.pixelSize: Appearance.fontSize.normal
                                                color: menuItemInstance.highlighted ? Theme.onPrimary : Theme.surfaceText
                                                horizontalAlignment: Text.AlignLeft
                                                verticalAlignment: Text.AlignVCenter
                                                elide: Text.ElideRight
                                                leftPadding: Appearance.spacing.normal
                                                rightPadding: Appearance.spacing.normal
                                            }

                                            background: Rectangle {
                                                implicitWidth: 200
                                                implicitHeight: 40
                                                color: menuItemInstance.highlighted ? Theme.primary : "transparent"
                                                radius: Appearance.rounding.small
                                            }

                                            onTriggered: {
                                                var selectedMode = modelData;
                                                var modeCmd = selectedMode.width + "x" + selectedMode.height + "@" + selectedMode.refresh;
                                                runOutputCommand("mode", currentMonitor.name, modeCmd);
                                            }
                                        }
                                        
                                        onObjectAdded: (index, object) => resolutionMenu.insertItem(index, object)
                                        onObjectRemoved: (index, object) => resolutionMenu.removeItem(object)
                                    }
                                }
                            }
                        }
                    }
                }
                
                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    radius: Appearance.rounding.normal
                    color: refreshMouseArea.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Appearance.spacing.small

                        DankIcon {
                            name: "refresh"
                            size: Appearance.fontSize.normal
                            color: Theme.primary
                        }

                        StyledText {
                            text: "Refresh List"
                            font.pixelSize: Appearance.fontSize.normal
                            color: Theme.primary
                        }
                    }

                    MouseArea {
                        id: refreshMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: niriProcess.running = true
                    }
                }
            }
        }
    }
}
