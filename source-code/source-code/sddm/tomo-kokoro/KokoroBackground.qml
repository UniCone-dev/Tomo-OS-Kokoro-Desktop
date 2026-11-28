// Kokoro animated background: pastel sky gradient that follows the time of day, drifting soft orbs,
// a slowly turning enso ring and (at night) twinkling stars. Pure QtQuick + QtQuick.Shapes.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property bool dark: false          // dark palette (night) when timeOfDay is false
    property bool timeOfDay: false     // follow the clock: dawn -> day -> dusk -> night
    property bool animate: true
    property real intensity: 1.0       // 0..1 strength of orbs and ring
    property real debugHour: -1        // >=0 forces the hour (for screenshots)

    property real hour: debugHour >= 0 ? debugHour : (new Date().getHours() + new Date().getMinutes() / 60)
    property bool ready: false
    function clockHour() {
        if (debugHour >= 0) return debugHour
        var d = new Date(); return d.getHours() + d.getMinutes() / 60
    }
    Timer { interval: 60000; running: root.timeOfDay; repeat: true; triggeredOnStart: true; onTriggered: root.hour = root.clockHour() }
    Component.onCompleted: ready = true

    // palette keyframes: [hour, top, bottom, orb1, orb2, orb3, night factor]
    readonly property var keys: [
        [0,  "#12172E", "#262B5C", "#8E96E6", "#6FC3DA", "#F4A6BA", 1.0],
        [5,  "#2A2F5E", "#7A6FB0", "#F4A6BA", "#8E96E6", "#F6D07E", 0.6],
        [7,  "#F9C9D8", "#FBE3C6", "#F6D07E", "#F4A6BA", "#8E96E6", 0.0],
        [12, "#CFE8F7", "#F6DCE8", "#86CBDD", "#F4A6BA", "#B4B8EE", 0.0],
        [17, "#BFD6F2", "#F9D3C6", "#F6D07E", "#F4A6BA", "#8E96E6", 0.0],
        [19, "#6C5FA8", "#F2A2A6", "#8E96E6", "#EE9A5A", "#F4A6BA", 0.25],
        [21, "#1B2142", "#3A3470", "#8E96E6", "#F4A6BA", "#6FC3DA", 0.85],
        [24, "#12172E", "#262B5C", "#8E96E6", "#6FC3DA", "#F4A6BA", 1.0]
    ]
    function mixc(a, b, t) {
        var ca = Qt.color(a), cb = Qt.color(b)
        return Qt.rgba(ca.r + (cb.r - ca.r) * t, ca.g + (cb.g - ca.g) * t, ca.b + (cb.b - ca.b) * t, 1)
    }
    function palette() {
        var h = timeOfDay ? hour : (dark ? 23 : 12)
        var i = 0
        while (i < keys.length - 2 && h >= keys[i + 1][0]) i++
        var a = keys[i], b = keys[i + 1], t = (h - a[0]) / (b[0] - a[0])
        t = t * t * (3 - 2 * t)
        return { top: mixc(a[1], b[1], t), bottom: mixc(a[2], b[2], t), o1: mixc(a[3], b[3], t), o2: mixc(a[4], b[4], t), o3: mixc(a[5], b[5], t), night: a[6] + (b[6] - a[6]) * t }
    }
    property var pal: palette()

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.pal.top; Behavior on color { enabled: root.ready; ColorAnimation { duration: 1500 } } }
            GradientStop { position: 1.0; color: root.pal.bottom; Behavior on color { enabled: root.ready; ColorAnimation { duration: 1500 } } }
        }
    }

    // ---- stars (night only)
    Item {
        anchors.fill: parent
        opacity: Math.max(0, (root.pal.night - 0.35) / 0.65)
        visible: opacity > 0.01
        Repeater {
            model: 46
            Rectangle {
                property real sz: 1.5 + ((index * 37) % 5) * 0.7
                x: ((index * 7919) % 1000) / 1000 * root.width
                y: ((index * 104729) % 1000) / 1000 * root.height * 0.7
                width: sz; height: sz; radius: sz / 2; color: "white"; opacity: 0.35
                SequentialAnimation on opacity {
                    running: root.animate && root.visible; loops: Animation.Infinite
                    PauseAnimation { duration: (index * 211) % 2500 }
                    NumberAnimation { to: 0.95; duration: 1400 + (index % 5) * 300; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.2; duration: 1800 + (index % 4) * 250; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ---- soft orbs
    component Orb: Shape {
        id: orb
        property color tint: "white"
        property real baseX: 0.2
        property real baseY: 0.2
        property real size: 0.6
        property int period: 40000
        property real phase: 0
        width: root.width * size; height: width
        x: root.width * baseX - width / 2; y: root.height * baseY - height / 2
        opacity: 0.7 * root.intensity
        layer.enabled: false
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: orb.width / 2; centerY: orb.height / 2; centerRadius: orb.width / 2
                focalX: orb.width / 2; focalY: orb.height / 2
                GradientStop { position: 0.0; color: Qt.rgba(orb.tint.r, orb.tint.g, orb.tint.b, 0.85) }
                GradientStop { position: 0.55; color: Qt.rgba(orb.tint.r, orb.tint.g, orb.tint.b, 0.28) }
                GradientStop { position: 1.0; color: Qt.rgba(orb.tint.r, orb.tint.g, orb.tint.b, 0.0) }
            }
            PathAngleArc { centerX: orb.width / 2; centerY: orb.height / 2; radiusX: orb.width / 2; radiusY: orb.width / 2; startAngle: 0; sweepAngle: 360 }
        }
        transform: Translate { id: drift }
        SequentialAnimation {
            running: root.animate && root.visible; loops: Animation.Infinite
            ParallelAnimation {
                NumberAnimation { target: drift; property: "x"; to: root.width * 0.06; duration: orb.period / 2; easing.type: Easing.InOutSine }
                NumberAnimation { target: drift; property: "y"; to: -root.height * 0.05; duration: orb.period / 2; easing.type: Easing.InOutSine }
            }
            ParallelAnimation {
                NumberAnimation { target: drift; property: "x"; to: -root.width * 0.05; duration: orb.period / 2; easing.type: Easing.InOutSine }
                NumberAnimation { target: drift; property: "y"; to: root.height * 0.06; duration: orb.period / 2; easing.type: Easing.InOutSine }
            }
        }
    }
    Orb { tint: root.pal.o1; baseX: 0.18; baseY: 0.22; size: 0.62; period: 38000 }
    Orb { tint: root.pal.o2; baseX: 0.82; baseY: 0.30; size: 0.70; period: 52000 }
    Orb { tint: root.pal.o3; baseX: 0.50; baseY: 0.95; size: 0.80; period: 46000 }

    // ---- enso ring (the brand mark, huge and faint)
    Shape {
        id: ring
        property real s: Math.min(root.width, root.height) * 1.05
        width: s; height: s
        x: root.width * 0.72 - s / 2; y: root.height * 0.52 - s / 2
        opacity: (root.pal.night > 0.5 ? 0.20 : 0.34) * root.intensity
        RotationAnimator on rotation { from: 0; to: 360; duration: 120000; loops: Animation.Infinite; running: root.animate && root.visible }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.pal.night > 0.5 ? "#C9CEF8" : "white"
            strokeWidth: ring.s * 0.012
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.s / 2; centerY: ring.s / 2; radiusX: ring.s * 0.46; radiusY: ring.s * 0.46; startAngle: -32; sweepAngle: 292 }
        }
    }
}
