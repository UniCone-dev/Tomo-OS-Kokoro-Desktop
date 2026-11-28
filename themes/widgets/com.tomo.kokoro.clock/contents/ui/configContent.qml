import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Kokoro.js" as K

KCM.SimpleKCM {
    id: page

    property alias cfg_showDate: showDate.checked
    property alias cfg_showSeconds: showSeconds.checked
    property alias cfg_timeMode: timeMode.currentIndex
    property alias cfg_dateStyle: dateStyle.currentIndex
    property alias cfg_dateFormat: dateFormat.text
    property alias cfg_layoutStyle: layoutStyle.currentIndex
    property alias cfg_alignment: alignment.currentIndex
    property alias cfg_fontSize: fontSize.value
    property alias cfg_dateFontSize: dateFontSize.value
    property alias cfg_localeOverride: localeField.text

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Time") }
        QQC2.ComboBox {
            id: timeMode
            Kirigami.FormData.label: i18n("Time format:")
            model: [i18n("24-hour"), i18n("12-hour (AM/PM)"), i18n("Follow system language")]
        }
        QQC2.CheckBox { id: showSeconds; text: i18n("Show seconds") }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Date") }
        QQC2.CheckBox { id: showDate; text: i18n("Show date") }
        QQC2.ComboBox {
            id: dateStyle
            Kirigami.FormData.label: i18n("Date style:")
            enabled: showDate.checked
            model: [i18n("Long, in your language (Friday, 13 November 2026)"),
                    i18n("Short numeric"),
                    i18n("Compact with weekday (2026年11月13日(金))"),
                    i18n("Custom pattern")]
        }
        QQC2.TextField {
            id: dateFormat
            Kirigami.FormData.label: i18n("Custom pattern:")
            enabled: showDate.checked && dateStyle.currentIndex === 3
            placeholderText: "dddd, d MMMM yyyy"
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Pattern letters: d dd ddd dddd (day / weekday), M MM MMM MMMM (month), yy yyyy (year). Names always appear in the chosen language.")
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Language") }
        QQC2.ComboBox {
            id: localeBox
            Kirigami.FormData.label: i18n("Show date in:")
            textRole: "label"
            valueRole: "code"
            model: {
                var out = [];
                for (var i = 0; i < K.LOCALES.length; i++)
                    out.push({label: i === 0 ? i18n("System default") : K.LOCALES[i][0], code: K.LOCALES[i][1]});
                return out;
            }
            currentIndex: {
                for (var i = 0; i < K.LOCALES.length; i++)
                    if (K.LOCALES[i][1] === localeField.text) return i;
                return 0;
            }
            onActivated: localeField.text = currentValue
        }
        QQC2.TextField {
            id: localeField
            Kirigami.FormData.label: i18n("Locale code:")
            placeholderText: i18n("empty = system language (e.g. hi_IN, ja_JP)")
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Layout") }
        QQC2.ComboBox {
            id: layoutStyle
            Kirigami.FormData.label: i18n("Layout:")
            model: [i18n("Stacked (time above date)"), i18n("Side by side")]
        }
        QQC2.ComboBox {
            id: alignment
            Kirigami.FormData.label: i18n("Alignment:")
            model: [i18n("Center"), i18n("Left")]
        }
        SliderSpin { id: fontSize; Kirigami.FormData.label: i18n("Time size:"); minimum: 14; maximum: 120 }
        SliderSpin { id: dateFontSize; Kirigami.FormData.label: i18n("Date size:"); minimum: 8; maximum: 48 }
    }
}
