import QtQuick
import qs.Common
import qs.Widgets

StyledRect {
    id: root

    property string path: ""

    radius: Theme.cornerRadius / 2
    color: Theme.surfaceContainerHighest
    clip: true

    Image {
        id: image
        anchors.fill: parent
        source: root.path ? "file://" + root.path : ""
        sourceSize.height: Math.max(64, Math.ceil(root.height * 2))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    DankIcon {
        anchors.centerIn: parent
        name: "sports_esports"
        size: Math.min(root.width, root.height) * 0.5
        color: Theme.surfaceVariantText
        visible: image.status !== Image.Ready
    }
}
