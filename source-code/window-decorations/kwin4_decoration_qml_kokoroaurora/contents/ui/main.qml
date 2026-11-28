// Kokoro Aurora v2.3 - Plasma 6 Aurorae QML window decoration
// Derived from the supplied TomoOS QML decoration and Kokoro Aurorae SVGs.
// SPDX-License-Identifier: MIT
//
// v2.1 hardening (see README "What was fixed"):
//  * every config value is parsed defensively (names, combo-box indexes, "true"/"false" strings)
//  * button types are resolved without hard-failing when an enum name is missing
//  * the frame is drawn with plain Rectangles (works with Aurorae's software renderer)
//  * if an SVG button icon cannot be loaded, a native drawn button is shown instead
import QtQuick
import org.kde.kwin.decoration

Decoration {
    id: root
    alpha: true

    // ------------------------------------------------------------------
    // Config helpers. decoration.readConfig() is not reactive: KWin
    // recreates the decoration when settings are applied.
    // ------------------------------------------------------------------
    function cfg(key, def) {
        try {
            var v = decoration.readConfig(key, def);
            return (v === undefined || v === null) ? def : v;
        } catch (e) {
            return def;
        }
    }
    function cfgInt(key, def, lo, hi) {
        var n = Number(cfg(key, def));
        if (!isFinite(n)) n = def;
        return Math.max(lo, Math.min(hi, Math.round(n)));
    }
    function cfgBool(key, def) {
        var v = cfg(key, def);
        if (typeof v === "boolean") return v;
        var s = String(v).toLowerCase().trim();
        if (s === "true" || s === "1" || s === "yes" || s === "on") return true;
        if (s === "false" || s === "0" || s === "no" || s === "off") return false;
        return def;
    }
    // Accepts the option name ("Sky"), any letter case, or a combo-box index ("3").
    function cfgChoice(key, names, def) {
        var s = String(cfg(key, def)).trim();
        for (var i = 0; i < names.length; ++i) {
            if (names[i].toLowerCase() === s.toLowerCase()) return names[i];
        }
        if (s !== "") {
            var n = Number(s);
            if (isFinite(n) && Math.floor(n) === n && n >= 0 && n < names.length) return names[n];
        }
        return def;
    }
    function enumValue(names, fallback) {
        for (var i = 0; i < names.length; ++i) {
            try {
                var v = DecorationOptions[names[i]];
                if (typeof v === "number") return v;
            } catch (e) {}
        }
        return fallback;
    }

    // ------------------------------------------------------------------
    // User-adjustable values
    // ------------------------------------------------------------------
    readonly property var paletteNames: ["Mint", "Lavender", "Sakura", "Sky", "Gray"]
    readonly property string paletteName: cfgChoice("Palette", paletteNames, "Mint")
    // Auto follows the active colour scheme, so every light/dark global theme just works.
    readonly property string appearance: cfgChoice("Appearance", ["Auto", "Light", "Dark"], "Auto")
    function lum(c) { return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b; }
    function validColor(c) { return c !== undefined && c !== null && typeof c.r === "number" && !isNaN(c.r); }
    readonly property bool schemeDark: {
        try {
            var tb = options.titleBarColor;
            if (validColor(tb)) return lum(tb) < 0.5;
            var fc = options.fontColor;
            if (validColor(fc)) return lum(fc) > 0.5;
        } catch (e) {}
        return false;
    }
    readonly property bool darkMode: appearance === "Dark" || (appearance === "Auto" && schemeDark)
    readonly property int cornerRadiusSetting: cfgInt("CornerRadius", 18, 0, 36)
    readonly property int titlebarHeight: cfgInt("TitlebarHeight", 40, 30, 72)
    readonly property int borderWidth: cfgInt("BorderWidth", 8, 0, 20)
    readonly property int buttonSize: cfgInt("ButtonSize", 30, 20, 44)
    readonly property int buttonIconSize: cfgInt("ButtonIconSize", 35, 16, 40)
    readonly property int buttonSpacing: cfgInt("ButtonSpacing", 3, 0, 24)
    readonly property int titleFontSize: cfgInt("TitleFontSize", 9, 9, 24)
    readonly property int titlePadding: cfgInt("TitlePadding", 9, 0, 32)
    readonly property string titleAlignment: cfgChoice("TitleAlignment", ["Left", "Center", "Right"], "Left")
    readonly property string headerStyle: cfgChoice("HeaderStyle", ["Gradient", "Solid"], "Gradient")
    readonly property int headerOpacity: cfgInt("HeaderOpacity", 100, 30, 100)
    readonly property int bodyOpacity: cfgInt("BodyOpacity", 92, 30, 100)
    readonly property int inactiveDim: cfgInt("InactiveDim", 40, 0, 80)
    readonly property int animationDuration: cfgInt("AnimationDuration", 190, 0, 700)
    readonly property bool animationsEnabled: cfgBool("AnimationsEnabled", true)
    readonly property bool shineEnabled: cfgBool("ShineEnabled", true)
    readonly property bool glowEnabled: cfgBool("GlowEnabled", true)
    readonly property bool outlineEnabled: cfgBool("OutlineEnabled", true)
    readonly property bool titleShadowEnabled: cfgBool("TitleShadowEnabled", false)
    readonly property int hoverScale: cfgInt("HoverScale", 112, 100, 140)
    readonly property bool debugLog: cfgBool("DebugLog", false)

    readonly property int animDuration: animationsEnabled ? animationDuration : 0
    readonly property bool isActive: decoration.client.active
    readonly property bool maxed: decoration.client.maximized
    readonly property real r: maxed ? 0 : cornerRadiusSetting
    readonly property real side: maxed ? 0 : borderWidth
    // Only folders that exist in contents/ui/icons/ are ever referenced.
    readonly property string iconVariant: "Kokoro" + (paletteName === "Gray" ? "Mint" : paletteName) + (darkMode ? "Dark" : "")

    // KDecoration button type ids (names first, documented numeric ids as fallback).
    readonly property int tMenu: enumValue(["DecorationButtonMenu"], 0)
    readonly property int tAppMenu: enumValue(["DecorationButtonApplicationMenu"], 1)
    readonly property int tAllDesktops: enumValue(["DecorationButtonOnAllDesktops"], 2)
    readonly property int tMinimize: enumValue(["DecorationButtonMinimize"], 3)
    readonly property int tMaximize: enumValue(["DecorationButtonMaximizeRestore", "DecorationButtonMaximize"], 4)
    readonly property int tClose: enumValue(["DecorationButtonClose"], 5)
    readonly property int tHelp: enumValue(["DecorationButtonQuickHelp", "DecorationButtonContextHelp"], 6)
    readonly property int tShade: enumValue(["DecorationButtonShade"], 7)
    readonly property int tKeepBelow: enumValue(["DecorationButtonKeepBelow"], 8)
    readonly property int tKeepAbove: enumValue(["DecorationButtonKeepAbove"], 9)

    function paletteColor(role) {
        if (paletteName === "Lavender") {
            if (role === "left") return darkMode ? "#5b5292" : "#988ee0";
            if (role === "right") return darkMode ? "#413974" : "#7f75ca";
            if (role === "text") return darkMode ? "#f0edff" : "#ffffff";
        } else if (paletteName === "Sakura") {
            if (role === "left") return darkMode ? "#935060" : "#fbadaf";
            if (role === "right") return darkMode ? "#753746" : "#e79597";
            if (role === "text") return darkMode ? "#fdeef1" : "#4d1b27";
        } else if (paletteName === "Sky") {
            if (role === "left") return darkMode ? "#3d6a95" : "#7ab9f0";
            if (role === "right") return darkMode ? "#254f77" : "#60a2db";
            if (role === "text") return darkMode ? "#eaf5ff" : "#0f3358";
        } else if (paletteName === "Gray") {
            if (role === "left") return darkMode ? "#51535b" : "#b7b7b8";
            if (role === "right") return darkMode ? "#383a41" : "#9f9fa0";
            if (role === "text") return darkMode ? "#efeff3" : "#2a2c32";
        } else {
            if (role === "left") return darkMode ? "#3b7165" : "#8cd5c9";
            if (role === "right") return darkMode ? "#24564b" : "#72beb2";
            if (role === "text") return darkMode ? "#eafaf3" : "#143b33";
        }
        return "#eafaf3";
    }

    readonly property color hdrLeftBase: paletteColor("left")
    readonly property color hdrRightBase: paletteColor("right")
    readonly property real hdrAlpha: headerOpacity / 100
    readonly property color hdrLeft: Qt.rgba(hdrLeftBase.r, hdrLeftBase.g, hdrLeftBase.b, hdrAlpha)
    readonly property color hdrRight: Qt.rgba(hdrRightBase.r, hdrRightBase.g, hdrRightBase.b,
                                              hdrAlpha)
    readonly property color hdrRightEff: headerStyle === "Solid" ? hdrLeft : hdrRight
    readonly property color txtCol: paletteColor("text")
    readonly property color bodySolid: darkMode ? "#25222c" : "#f6f2ef"
    readonly property color bodyCol: Qt.rgba(bodySolid.r, bodySolid.g, bodySolid.b, bodyOpacity / 100)
    readonly property color lineCol: darkMode ? "#24ffffff" : "#1c000000"

    DecorationOptions { id: options; deco: decoration }

    // ------------------------------------------------------------------
    // Borders (titlebar height lives in borders.top)
    // ------------------------------------------------------------------
    function applyBorders(b, sideW, bottomW, topW) {
        if (!b) return;
        try { b.setBorders(sideW); } catch (e) {}
        try { b.left = sideW; b.right = sideW; b.bottom = bottomW; b.top = topW; } catch (e) {}
        try { b.setTitle(topW); } catch (e) {}
    }
    function refreshBorders() {
        try {
            applyBorders(borders, side, side, titlebarHeight);
            applyBorders(maximizedBorders, 0, 0, titlebarHeight);
        } catch (e) {}
    }
    Component.onCompleted: {
        refreshBorders();
        if (debugLog) {
            console.warn("KokoroAurora: palette=" + paletteName + " appearance=" + appearance + (appearance === "Auto" ? "(scheme dark=" + schemeDark + ")" : "")
                + " radius=" + cornerRadiusSetting + " titlebar=" + titlebarHeight
                + " border=" + borderWidth + " iconVariant=" + iconVariant
                + " types(close/min/max)=" + tClose + "/" + tMinimize + "/" + tMaximize);
        }
    }

    // ------------------------------------------------------------------
    // Frame: plain Rectangles only (no Shape / layer), so it also renders
    // with Aurorae's software scene graph and in the settings preview.
    // ------------------------------------------------------------------
    readonly property real hdrH: titlebarHeight + r + 2

    // Frame body below the titlebar (only the bottom corners are visible).
    Item {
        x: 0
        y: root.titlebarHeight
        width: root.width
        height: Math.max(0, root.height - root.titlebarHeight)
        clip: true
        Rectangle {
            x: 0
            y: -(root.r + 2)
            width: parent.width
            height: parent.height + root.r + 2
            radius: root.r
            color: root.bodyCol
            antialiasing: true
        }
    }

    // Titlebar surface (only the top corners are visible).
    Item {
        id: header
        x: 0
        y: 0
        width: root.width
        height: root.titlebarHeight
        clip: true

        Rectangle {
            width: parent.width
            height: root.hdrH
            radius: root.r
            antialiasing: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: root.hdrLeft }
                GradientStop { position: 1.0; color: root.hdrRightEff }
            }
        }
        Rectangle {
            visible: root.shineEnabled && root.headerStyle !== "Solid"
            width: parent.width
            height: root.hdrH
            radius: root.r
            antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#59ffffff" }
                GradientStop { position: Math.min(0.98, (root.titlebarHeight * 0.5) / root.hdrH); color: "#14ffffff" }
                GradientStop { position: Math.min(0.99, root.titlebarHeight / root.hdrH); color: "#00ffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }
        Rectangle {
            width: parent.width
            height: root.hdrH
            radius: root.r
            antialiasing: true
            color: root.bodySolid
            opacity: root.isActive ? 0.0 : root.inactiveDim / 100
            Behavior on opacity { NumberAnimation { duration: root.animDuration } }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.outlineEnabled && !root.maxed
        radius: root.r
        color: "transparent"
        border.width: 1
        border.color: root.lineCol
        antialiasing: true
    }

    // ------------------------------------------------------------------
    // Buttons
    // ------------------------------------------------------------------
    Component {
        id: buttonComp

        DecorationButton {
            id: btn
            buttonType: modelData

            readonly property int bt: buttonType
            readonly property string kind:
                  bt === root.tClose ? "close"
                : bt === root.tMinimize ? "minimize"
                : bt === root.tMaximize ? (root.maxed ? "restore" : "maximize")
                : bt === root.tAllDesktops ? "alldesktops"
                : bt === root.tKeepAbove ? "keepabove"
                : bt === root.tKeepBelow ? "keepbelow"
                : bt === root.tShade ? "shade"
                : bt === root.tHelp ? "help"
                : (bt === root.tMenu || bt === root.tAppMenu) ? "menu"
                : "spacer"
            readonly property bool spacer: kind === "spacer"
            readonly property bool isMenu: kind === "menu"
            readonly property bool hot: (btn.hovered === true) || hover.hovered
            readonly property bool down: btn.pressed === true
            readonly property string iconState: !btn.enabled ? "deactivated"
                : (!root.isActive ? "inactive" : ((btn.down || btn.checked) ? "pressed" : (btn.hot ? "hover" : "active")))
            readonly property color glowColor: kind === "close" ? "#ee5656"
                : (kind === "minimize" ? "#f5c230" : (kind === "maximize" || kind === "restore" ? "#5acb8d" : root.hdrLeftBase))

            width: spacer ? Math.max(4, root.buttonSpacing) : root.buttonSize
            height: root.buttonSize

            HoverHandler { id: hover }

            Item {
                id: visual
                anchors.centerIn: parent
                width: root.buttonIconSize
                height: root.buttonIconSize
                visible: !btn.spacer
                opacity: root.isActive ? 1.0 : 0.78
                scale: btn.down ? 0.90 : (btn.hot ? root.hoverScale / 100.0 : 1.0)
                Behavior on opacity { NumberAnimation { duration: root.animDuration } }
                Behavior on scale {
                    NumberAnimation { duration: root.animDuration; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 1.18
                    height: parent.height * 1.18
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: btn.glowColor
                    opacity: root.glowEnabled && btn.hot ? 0.36 : 0.0
                    scale: btn.hot ? 1.10 : 0.92
                    Behavior on opacity { NumberAnimation { duration: root.animDuration } }
                    Behavior on scale { NumberAnimation { duration: root.animDuration; easing.type: Easing.OutCubic } }
                }

                // Kokoro SVG artwork (state-specific files in icons/<variant>/).
                Image {
                    id: svgIcon
                    anchors.fill: parent
                    visible: status === Image.Ready
                    source: (btn.spacer || btn.isMenu) ? ""
                        : Qt.resolvedUrl("icons/" + root.iconVariant + "/" + btn.kind + "-" + btn.iconState + ".svg")
                    sourceSize: Qt.size(root.buttonIconSize * 2, root.buttonIconSize * 2)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    asynchronous: false
                }

                // Native fallback, only shown when the SVG could not be loaded.
                Item {
                    anchors.fill: parent
                    visible: !btn.spacer && !btn.isMenu && svgIcon.status !== Image.Ready

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: !root.isActive || !btn.enabled ? "#c9d0e0" : btn.glowColor
                        border.width: 1
                        border.color: "#80ffffff"
                    }
                    // cross (close)
                    Rectangle {
                        visible: btn.kind === "close"
                        anchors.centerIn: parent
                        width: parent.width * 0.5; height: 2; radius: 1; color: "white"; rotation: 45
                    }
                    Rectangle {
                        visible: btn.kind === "close"
                        anchors.centerIn: parent
                        width: parent.width * 0.5; height: 2; radius: 1; color: "white"; rotation: -45
                    }
                    // bar (minimize)
                    Rectangle {
                        visible: btn.kind === "minimize"
                        anchors.centerIn: parent
                        width: parent.width * 0.46; height: 2; radius: 1; color: "white"
                    }
                    // square (maximize / restore)
                    Rectangle {
                        visible: btn.kind === "maximize" || btn.kind === "restore"
                        anchors.centerIn: parent
                        width: parent.width * 0.36; height: width
                        color: "transparent"; border.width: 2; border.color: "white"; radius: 1
                    }
                    // dot (everything else)
                    Rectangle {
                        visible: btn.kind !== "close" && btn.kind !== "minimize"
                              && btn.kind !== "maximize" && btn.kind !== "restore"
                        anchors.centerIn: parent
                        width: parent.width * 0.3; height: width; radius: width / 2; color: "white"
                    }
                }
            }

            // The menu button shows the live application icon (as in the source theme).
            Component.onCompleted: {
                if (root.debugLog) console.warn("KokoroAurora: button type=" + bt + " kind=" + kind);
                if (isMenu) {
                    try {
                        Qt.createQmlObject(
                            'import QtQuick; import org.kde.kirigami as Kirigami; ' +
                            'Kirigami.Icon { anchors.fill: parent; source: decoration.client.icon }', visual);
                    } catch (e) { }
                }
            }
        }
    }

    Row {
        id: leftRow
        x: root.titlePadding
        y: (root.titlebarHeight - root.buttonSize) / 2
        spacing: root.buttonSpacing
        Repeater {
            model: options.titleButtonsLeft
            delegate: buttonComp
        }
    }
    Row {
        id: rightRow
        y: (root.titlebarHeight - root.buttonSize) / 2
        anchors.right: parent.right
        anchors.rightMargin: root.titlePadding
        spacing: root.buttonSpacing
        Repeater {
            model: options.titleButtonsRight
            delegate: buttonComp
        }
    }
    Text {
        id: titleText
        x: leftRow.x + leftRow.width + (leftRow.width > 0 ? 10 : 0)
        y: 0
        height: root.titlebarHeight
        width: Math.max(0, rightRow.x - 10 - x)
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: root.titleAlignment === "Center" ? Text.AlignHCenter
            : (root.titleAlignment === "Right" ? Text.AlignRight : Text.AlignLeft)
        elide: Text.ElideRight
        text: decoration.client.caption
        color: root.txtCol
        font.pixelSize: root.titleFontSize
        font.weight: Font.DemiBold
        style: root.titleShadowEnabled ? Text.Raised : Text.Normal
        styleColor: root.darkMode ? "#66000000" : "#44ffffff"
        opacity: root.isActive ? 1.0 : 0.72
        Behavior on opacity { NumberAnimation { duration: root.animDuration } }
    }
}
