import QtQuick

// Soft translucent "glass" card: shadow, solid/gradient fill, border and shine.
// Children are placed inside the content area (the card minus the shadow room).
Item {
    id: card

    property color baseColor: "#FFFFFF"
    property color gradientColor: "#F2ECEC"
    property bool gradientEnabled: true
    property int gradientDirection: 2          // 0 vertical, 1 horizontal, 2 diagonal
    property real fillOpacity: 0.92            // 0..1
    property real radius: 22
    property int borderWidth: 1
    property color borderColor: "#FFFFFF"
    property real borderOpacity: 0.6
    property bool shadowEnabled: true
    property real shadowStrength: 0.3          // 0..1
    property int shineStyle: 3                 // 0 none, 1 gloss, 2 streaks, 3 both
    property real shineStrength: 0.5           // 0..1
    property bool shineOnTop: false            // draw shine above the content (photos)

    readonly property int inset: shadowEnabled ? 14 : 0
    readonly property real contentW: Math.max(0, width - 2 * inset)
    readonly property real contentH: Math.max(0, height - 2 * inset)

    default property alias content: contentItem.data

    GlassLayer {
        anchors.fill: parent
        card: card
        mode: "back"
    }

    Item {
        id: contentItem
        x: card.inset
        y: card.inset
        width: card.contentW
        height: card.contentH
    }

    GlassLayer {
        anchors.fill: parent
        card: card
        mode: "front"
        visible: card.shineOnTop
        enabled: false
    }
}
