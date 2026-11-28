import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "Kokoro.js" as K

PlasmoidItem {
    id: root

    // The black box fix: do not let Plasma paint its own (dark) frame behind the card.
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    width: 262
    height: 150
    Layout.minimumWidth: 150
    Layout.minimumHeight: 80
    Layout.preferredWidth: 262
    Layout.preferredHeight: 150

    readonly property var cfg: plasmoid.configuration
    property date now: new Date()
    readonly property var loc: (cfg.localeOverride && cfg.localeOverride.length > 0) ? Qt.locale(cfg.localeOverride) : Qt.locale()
    readonly property string lang: K.langOf(loc)
    readonly property bool sideBySide: cfg.layoutStyle === 1
    readonly property real baseW: sideBySide ? 300 : 234
    readonly property real baseH: sideBySide ? 72 : 122
    readonly property real sc: (cfg.autoScale ? Math.max(0.4, Math.min(card.contentW / baseW, card.contentH / baseH)) : 1.0) * cfg.fontScale / 100.0
    readonly property string family: cfg.fontFamily.length > 0 ? cfg.fontFamily : Qt.application.font.family
    readonly property color txt: cfg.textColor

    function timeText() {
        var secs = cfg.showSeconds;
        var p;
        if (cfg.timeMode === 2) {
            p = loc.timeFormat(Locale.ShortFormat);
            if (secs)
                p = p.replace(/mm/, "mm:ss");
        } else if (cfg.timeMode === 1) {
            p = secs ? "h:mm:ss AP" : "h:mm AP";
        } else {
            p = secs ? "HH:mm:ss" : "HH:mm";
        }
        return loc.toString(now, p);
    }

    function dateText() {
        switch (cfg.dateStyle) {
        case 0: return loc.toString(now, loc.dateFormat(Locale.LongFormat));
        case 1: return loc.toString(now, loc.dateFormat(Locale.ShortFormat));
        case 3: return loc.toString(now, cfg.dateFormat);
        default: return loc.toString(now, K.compactDatePattern(lang));
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    GlassCard {
        id: card
        anchors.fill: parent
        baseColor: cfg.backgroundColor
        gradientColor: cfg.backgroundColor2
        gradientEnabled: cfg.useGradient
        gradientDirection: cfg.gradientDirection
        fillOpacity: cfg.opacity / 100.0
        radius: cfg.cornerRadius
        borderWidth: cfg.borderWidth
        borderColor: cfg.borderColor
        borderOpacity: cfg.borderOpacity / 100.0
        shadowEnabled: cfg.shadowEnabled
        shadowStrength: cfg.shadowStrength / 100.0
        shineStyle: cfg.shineStyle
        shineStrength: cfg.shineStrength / 100.0

        GridLayout {
            anchors.fill: parent
            anchors.margins: cfg.padding * root.sc
            columns: root.sideBySide ? 2 : 1
            rowSpacing: 2 * root.sc
            columnSpacing: 14 * root.sc

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: !root.sideBySide || !cfg.showDate
                horizontalAlignment: cfg.alignment === 1 ? Text.AlignLeft : Text.AlignHCenter
                verticalAlignment: root.sideBySide ? Text.AlignVCenter : (cfg.showDate ? Text.AlignBottom : Text.AlignVCenter)
                text: root.timeText()
                color: root.txt
                font.family: root.family
                font.pixelSize: Math.max(10, Math.round(cfg.fontSize * root.sc))
                font.weight: Font.DemiBold
                fontSizeMode: Text.Fit
                minimumPixelSize: 8
                style: cfg.textShadow ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.35)
            }
            Text {
                visible: cfg.showDate
                Layout.fillWidth: true
                Layout.fillHeight: !root.sideBySide
                horizontalAlignment: root.sideBySide ? Text.AlignRight : (cfg.alignment === 1 ? Text.AlignLeft : Text.AlignHCenter)
                verticalAlignment: root.sideBySide ? Text.AlignVCenter : Text.AlignTop
                text: root.dateText()
                color: root.txt
                opacity: 0.72
                font.family: root.family
                font.pixelSize: Math.max(8, Math.round(cfg.dateFontSize * root.sc))
                fontSizeMode: Text.Fit
                minimumPixelSize: 7
                wrapMode: Text.NoWrap
                style: cfg.textShadow ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.35)
            }
        }
    }
}
