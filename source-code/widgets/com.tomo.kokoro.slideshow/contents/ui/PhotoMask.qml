import QtQuick
import QtQuick.Effects

// Optional: rounds the photo corners. Loaded through a Loader, so if QtQuick.Effects is
// missing the photo frame simply keeps square corners.
Item {
    id: m
    property Item source
    property real radius: 0

    Item {
        id: maskItem
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: m.radius
            color: "black"
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: m.source
        maskEnabled: true
        maskSource: maskItem
    }
}
