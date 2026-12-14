import QtQuick
import QtQuick.Effects
import qs.Common

Item {
    id: root

    property string path: ""
    property real strength: 0.5
    property real radius: Theme.cornerRadius

    visible: image.status === Image.Ready
    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Image {
        id: image
        anchors.fill: parent
        source: root.path ? "file://" + root.path : ""
        sourceSize.width: 512
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        opacity: root.strength
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "white"
            }
            GradientStop {
                position: 0.55
                color: "white"
            }
            GradientStop {
                position: 1.0
                color: "transparent"
            }
        }
    }
}
