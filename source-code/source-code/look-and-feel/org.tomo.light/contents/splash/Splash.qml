// Kokoro / Tomo OS Plasma splash screen. Plasma sets `stage` (1..6) as the session starts.
import QtQuick

Rectangle {
    id: root
    color: "#E6EBF4"
    property int stage: 0
    property bool dark: false
    property real prog: Math.min(1, stage / 5)

    KokoroBackground { id: bg; anchors.fill: parent; dark: root.dark; timeOfDay: false; intensity: 0.9; opacity: 0
        NumberAnimation on opacity { to: 1; duration: 700; running: true } }

    Item {
        id: content
        width: 360; height: 440
        anchors.centerIn: parent
        opacity: 0

        Image {
            id: logo
            source: "images/logo.png"
            width: 190; height: 190; smooth: true; mipmap: true
            anchors.horizontalCenter: parent.horizontalCenter
            y: 30; scale: 0.55; opacity: 0
            transformOrigin: Item.Center
        }
        Image {
            id: word
            source: "images/wordmark.png"
            width: 171; height: 109   // file is a 2x HiDPI image; keep the on-screen size
            anchors.horizontalCenter: parent.horizontalCenter
            y: 250; opacity: 0; smooth: true; mipmap: true
        }
        // progress pill
        Rectangle {
            id: track
            width: 260; height: 6; radius: 3
            anchors.horizontalCenter: parent.horizontalCenter
            y: 372; color: root.dark ? "#3A4259" : "#CBD3E4"; opacity: 0
            clip: true
            Rectangle {
                id: fill
                height: parent.height; radius: 3
                width: parent.width * root.prog
                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#F4A6BA" }
                    GradientStop { position: 0.55; color: "#8E96E6" }
                    GradientStop { position: 1.0; color: "#6FC3DA" }
                }
            }
            Rectangle {   // shimmer
                id: shimmer
                width: 70; height: parent.height; radius: 3; x: -width
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00FFFFFF" }
                    GradientStop { position: 0.5; color: "#88FFFFFF" }
                    GradientStop { position: 1.0; color: "#00FFFFFF" }
                }
                NumberAnimation on x { from: -70; to: 260; duration: 1500; loops: Animation.Infinite; running: root.stage >= 2 }
            }
        }
    }

    SequentialAnimation {
        id: intro
        running: root.stage >= 1
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: 450 }
        ParallelAnimation {
            NumberAnimation { target: logo; property: "opacity"; to: 1; duration: 600 }
            NumberAnimation { target: logo; property: "scale"; to: 1; duration: 1000; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            SequentialAnimation {
                PauseAnimation { duration: 350 }
                ParallelAnimation {
                    NumberAnimation { target: word; property: "opacity"; to: 1; duration: 700 }
                    NumberAnimation { target: word; property: "y"; from: 262; to: 250; duration: 700; easing.type: Easing.OutCubic }
                    NumberAnimation { target: track; property: "opacity"; to: 1; duration: 700 }
                }
            }
        }
        // idle breathing
        SequentialAnimation {
            loops: Animation.Infinite
            NumberAnimation { target: logo; property: "scale"; to: 1.045; duration: 1700; easing.type: Easing.InOutSine }
            NumberAnimation { target: logo; property: "scale"; to: 1.0; duration: 1700; easing.type: Easing.InOutSine }
        }
    }

    // gentle fade out when the desktop is ready
    NumberAnimation { id: outro; target: root; property: "opacity"; to: 0; duration: 450; running: root.stage >= 6 }
}
