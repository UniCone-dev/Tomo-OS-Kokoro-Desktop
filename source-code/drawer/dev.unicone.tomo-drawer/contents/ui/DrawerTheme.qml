// SPDX-License-Identifier: MIT
// Tomo Drawer - theme palette (4 built-in themes + "follow Plasma")
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

QtObject {
    // 0 Tomo Light, 1 Tomo Dark, 2 Tomo Glass, 3 Tomo Pastel, 4 Follow Plasma
    readonly property int themeId: plasmoid.configuration.themeId
    readonly property int bgType: plasmoid.configuration.backgroundType // 0 theme, 1 solid colour, 2 image

    readonly property var palettes: [
        { base: "#f4f5f9", stops: ["#f7f8fc", "#eef1f8", "#e1e7f2"], text: "#1b1d24", accent: "#3584e4", card: "#b3ffffff", radius: 16 },
        { base: "#1e1e22", stops: ["#2c2c31", "#222226", "#18181b"], text: "#f2f2f5", accent: "#78aeed", card: "#26ffffff", radius: 16 },
        { base: "#b5d6f0", stops: ["#c6e2f6", "#a9cbea", "#efbdcb"], text: "#1b2a3a", accent: "#0c9bd9", card: "#8cffffff", radius: 22 },
        { base: "#f5c4de", stops: ["#f7c3dc", "#d6c9f5", "#bfe8f4"], text: "#3b3452", accent: "#5fcfc2", card: "#a6ffffff", radius: 24 }
    ]
    // colours measured from the user's background image (filled in by TomoBackground)
    property bool imgReady: false
    property color imgAvg: "#808080"
    property color imgAccent: "#3584e4"
    readonly property bool imageAdaptive: plasmoid.configuration.imageAdaptive
    readonly property real dim: plasmoid.configuration.backgroundDim / 100
    readonly property bool useImage: bgType === 2 && imageAdaptive && imgReady
    // brightness of the image as the user actually sees it (after the dim layer)
    readonly property real imgBrightness: getPerceivedBrightness(imgAvg) * (1 - dim * 0.9)

    function setImagePalette(avg, accent) { imgAvg = avg; imgAccent = accent; imgReady = true; }
    function clearImagePalette() { imgReady = false; }

    readonly property bool followPlasma: themeId === 4
    readonly property var p: palettes[Math.max(0, Math.min(3, themeId))]

    // kept for compatibility with the original code: true when we override Plasma colours
    readonly property bool usingCustomTheme: !followPlasma || bgType !== 0

    readonly property color backgroundColor: bgType === 1 ? plasmoid.configuration.customBackgroundColor
                                           : useImage ? Qt.rgba(imgAvg.r * (1 - dim), imgAvg.g * (1 - dim), imgAvg.b * (1 - dim), 1)
                                           : followPlasma ? Kirigami.Theme.backgroundColor : p.base
    readonly property color textColor: bgType === 1 ? getReadableTextColor(backgroundColor)
                                     : useImage ? (imgBrightness < 0.55 ? "#f5f5f7" : "#1b1d24")
                                     : followPlasma ? Kirigami.Theme.textColor : p.text
    readonly property color softTextColor: soften(textColor, 0.225)
    readonly property color iconColor: soften(textColor, 0.1)

    // accent taken from the image, nudged so it stays visible on top of it
    readonly property color imageAccentFixed: imgBrightness < 0.55 ? Qt.lighter(imgAccent, 1.35) : Qt.darker(imgAccent, 1.25)
    readonly property color accentColor: useImage ? imageAccentFixed
                                       : followPlasma ? Kirigami.Theme.highlightColor : p.accent
    readonly property color cardColor: useImage ? (imgBrightness < 0.55 ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.55))
                                     : followPlasma ? Qt.rgba(textColor.r, textColor.g, textColor.b, 0.08) : p.card
    readonly property int cardRadius: followPlasma ? 12 : p.radius
    // always real colour values (the palette entries are plain strings, which Qt.rgba(c.r, ...) cannot read)
    readonly property var gradientStops: followPlasma ? [backgroundColor, backgroundColor, backgroundColor]
                                                      : [Qt.color(p.stops[0]), Qt.color(p.stops[1]), Qt.color(p.stops[2])]
    readonly property bool isDark: getPerceivedBrightness(backgroundColor) < .5

    function getReadableTextColor(backgroundColor) {
        return getPerceivedBrightness(backgroundColor) < .5 ? "#ddd" : "#222";
    }

    // Depending on the brightness of the color, make it brighter or darker by adjustment
    function soften(color, adjustment) {
        if (getPerceivedBrightness(color) > .5) {
            adjustment *= -1;
        }
        return brighten(color, adjustment);
    }

    // Adjust the perceived brightness of a color approximately by adjustment
    function brighten(color, adjustment) {
        // guard: a colour with no red (r = 0) used to give NaN and an invisible text colour
        const r0 = Math.max(color.r, 0.001);
        let relG = color.g / r0;
        let relB = color.b / r0;
        let initialBrightness = getPerceivedBrightness(color);

        let newR = Math.sqrt((Math.pow(initialBrightness + adjustment, 2) / (.299 + .587 * Math.pow(relG, 2) + .144 * Math.pow(relB, 2))));
        let newG = newR * relG;
        let newB = newR * relB;

        return Qt.rgba(newR, newG, newB, color.a);
    }

    // Method retrieved from http://alienryderflex.com/hsp.html
    function getPerceivedBrightness(color) {
        return Math.sqrt((Math.pow(color.r, 2) * .299) + (Math.pow(color.g, 2) * .587) + (Math.pow(color.b, 2) * .114));
    }
}
