import QtQuick
import qs.Common

Row {
    id: root

    property var tiles: []

    spacing: Theme.spacingM

    Repeater {
        model: root.tiles

        delegate: StatTile {
            required property var modelData
            width: (root.width - root.spacing * (root.tiles.length - 1)) / root.tiles.length
            icon: modelData.icon
            label: modelData.label
            value: modelData.value
            detail: modelData.detail ?? ""
        }
    }
}
