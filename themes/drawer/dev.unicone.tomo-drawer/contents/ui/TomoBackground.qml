// SPDX-License-Identifier: MIT
// Tomo Drawer - themed backdrop: gradient / solid colour / user image (+ blur, dim)
// The user's image is also sampled (tiny 32x32 copy) so text, cards and accent colour
// of the whole drawer follow the picture (dark picture -> light text, etc.).
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import org.kde.plasma.plasmoid
import Qt5Compat.GraphicalEffects

Item {
    id: bg
    property real progress: 1

    readonly property real op: plasmoid.configuration.backgroundOpacity / 100
    readonly property int bgType: plasmoid.configuration.backgroundType
    readonly property var stops: drawerTheme.gradientStops
    readonly property string rawPath: plasmoid.configuration.customBackgroundImagePath ?? ""
    readonly property string imageUrl: (bgType === 2 && rawPath !== "" && rawPath !== "/home")
                                       ? (rawPath.indexOf("://") > 0 ? rawPath : "file://" + rawPath) : ""

    function withAlpha(c, a) { const k = Qt.color(c); return Qt.rgba(k.r, k.g, k.b, a); }

    // theme gradient (type 0) or solid colour (type 1); under an image it stays opaque
    Rectangle {
        anchors.fill: parent
        color: withAlpha(drawerTheme.backgroundColor, bg.bgType === 2 ? 1 : bg.op)
        gradient: bg.bgType === 1 ? null : themeGradient
    }
    Gradient {
        id: themeGradient
        GradientStop { position: 0.0; color: bg.withAlpha(bg.stops[0], bg.bgType === 2 ? 1 : bg.op) }
        GradientStop { position: 0.5; color: bg.withAlpha(bg.stops[1], bg.bgType === 2 ? 1 : bg.op) }
        GradientStop { position: 1.0; color: bg.withAlpha(bg.stops[2], bg.bgType === 2 ? 1 : bg.op) }
    }

    // user background image
    Image {
        id: img
        anchors.fill: parent
        visible: false
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 2560
        sourceSize.height: 1440
        source: bg.imageUrl
    }
    FastBlur {
        anchors.fill: parent
        source: img
        radius: Math.round(plasmoid.configuration.backgroundBlur * 0.64)
        visible: bg.imageUrl !== "" && img.status === Image.Ready
        opacity: bg.op
    }
    // dim layer: keeps text readable on bright pictures
    Rectangle {
        anchors.fill: parent
        visible: bg.imageUrl !== "" && img.status === Image.Ready
        color: "black"
        opacity: bg.op * plasmoid.configuration.backgroundDim / 100
    }

    // ---- measure the picture: average colour + most colourful colour
    Canvas {
        id: sampler
        width: 32
        height: 32
        opacity: 0.01
        z: -1
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate

        property string src: bg.imageUrl

        function load() {
            if (src === "") { drawerTheme.clearImagePalette(); return; }
            loadImage(src);
        }
        onSrcChanged: load()
        Component.onCompleted: load()
        onImageLoaded: requestPaint()

        onPaint: {
            if (src === "" || !isImageLoaded(src)) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.drawImage(src, 0, 0, width, height);
            const d = ctx.getImageData(0, 0, width, height).data;
            let r = 0, g = 0, b = 0, n = 0;
            let ar = 0, ag = 0, ab = 0, aw = 0;
            for (let i = 0; i < d.length; i += 4) {
                if (d[i + 3] < 16) continue;
                r += d[i]; g += d[i + 1]; b += d[i + 2]; n++;
                const mx = Math.max(d[i], d[i + 1], d[i + 2]);
                const mn = Math.min(d[i], d[i + 1], d[i + 2]);
                const chroma = (mx - mn) / 255;
                const w = chroma * chroma * (mx / 255);
                ar += d[i] * w; ag += d[i + 1] * w; ab += d[i + 2] * w; aw += w;
            }
            if (n === 0) return;
            const avg = Qt.rgba(r / n / 255, g / n / 255, b / n / 255, 1);
            const acc = aw > 0.5 ? Qt.rgba(ar / aw / 255, ag / aw / 255, ab / aw / 255, 1) : "#3584e4";
            drawerTheme.setImagePalette(avg, acc);
        }
    }
}
