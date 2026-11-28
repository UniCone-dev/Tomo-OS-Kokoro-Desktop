// SPDX-License-Identifier: MIT
// Tomo Drawer - gently falling sakura petals (Kawaii style)
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick

Item {
    id: petals
    property bool running: true
    clip: true

    Timer {
        id: startTimer
        interval: 80
        running: petals.running
        onTriggered: { for (let i = 0; i < rep.count; i++) rep.itemAt(i).begin(); }
    }

    Repeater {
        id: rep
        model: 16
        delegate: Rectangle {
            id: p
            readonly property real sz: 9 + Math.random() * 13
            readonly property real fx: Math.random()
            readonly property real dur: 9000 + Math.random() * 8000
            readonly property real startFrac: Math.random()
            readonly property real x0: fx * petals.width

            function begin() {
                x = x0;
                y = startFrac * petals.height;
                firstFall.start();
                sway.start();
                spin.start();
            }

            width: sz
            height: sz * 0.68
            radius: sz / 2
            color: "#ffb7cb"
            opacity: 0.55
            rotation: Math.random() * 360
            x: 0
            y: -40

            SequentialAnimation {
                id: firstFall
                NumberAnimation { target: p; property: "y"; to: petals.height + 30
                                  duration: Math.max(500, (1 - p.startFrac) * p.dur) }
                SequentialAnimation {
                    loops: Animation.Infinite
                    NumberAnimation { target: p; property: "y"; from: -30; to: petals.height + 30; duration: p.dur }
                }
            }
            SequentialAnimation {
                id: sway
                loops: Animation.Infinite
                NumberAnimation { target: p; property: "x"; to: p.x0 + 38; duration: 2400; easing.type: Easing.InOutSine }
                NumberAnimation { target: p; property: "x"; to: p.x0 - 38; duration: 2400; easing.type: Easing.InOutSine }
            }
            NumberAnimation {
                id: spin
                target: p; property: "rotation"
                from: 0; to: 360
                duration: 5000 + Math.random() * 4000
                loops: Animation.Infinite
            }
        }
    }
}
