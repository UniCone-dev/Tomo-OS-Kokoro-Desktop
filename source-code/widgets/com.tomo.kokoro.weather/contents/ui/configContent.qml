import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Kokoro.js" as K

KCM.SimpleKCM {
    id: page

    property alias cfg_city: city.text
    property alias cfg_localizeCityName: localizeCity.checked
    property alias cfg_useManualCoords: manual.checked
    property alias cfg_latitude: lat.text
    property alias cfg_longitude: lon.text
    property alias cfg_temperatureUnit: tempUnit.currentIndex
    property alias cfg_windUnit: windUnit.currentIndex
    property alias cfg_refreshMinutes: refresh.value
    property alias cfg_showDegreeUnit: showDeg.checked
    property alias cfg_showFeelsLike: showFeels.checked
    property alias cfg_showLow: showLow.checked
    property alias cfg_showHigh: showHigh.checked
    property alias cfg_showHumidity: showHum.checked
    property alias cfg_showWind: showWind.checked
    property alias cfg_showUpdated: showUpd.checked
    property alias cfg_showAttribution: showAttr.checked
    property alias cfg_showForecast: showFc.checked
    property alias cfg_forecastDays: fcDays.value
    property alias cfg_iconStyle: iconStyle.currentIndex
    property alias cfg_localeOverride: localeField.text

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Location") }
        QQC2.TextField {
            id: city
            Kirigami.FormData.label: i18n("City:")
            placeholderText: i18n("e.g. Delhi, Tokyo or Paris, France")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Just type the city name. Coordinates are looked up automatically through Open-Meteo. Add the country after a comma if several cities share the name.")
        }
        QQC2.CheckBox { id: localizeCity; text: i18n("Show the city name in my language") }
        QQC2.CheckBox { id: manual; text: i18n("Use manual coordinates instead") }
        QQC2.TextField { id: lat; Kirigami.FormData.label: i18n("Latitude:"); enabled: manual.checked; placeholderText: "28.61" }
        QQC2.TextField { id: lon; Kirigami.FormData.label: i18n("Longitude:"); enabled: manual.checked; placeholderText: "77.21" }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Language") }
        QQC2.ComboBox {
            id: localeBox
            Kirigami.FormData.label: i18n("Show weather in:")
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
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Weather descriptions are translated for English, Hindi, Japanese, Chinese, Korean, Spanish, French, German, Portuguese, Russian and Italian. Other languages fall back to English.")
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Units and updates") }
        QQC2.ComboBox { id: tempUnit; Kirigami.FormData.label: i18n("Temperature:"); model: ["°C", "°F"] }
        QQC2.ComboBox { id: windUnit; Kirigami.FormData.label: i18n("Wind speed:"); model: ["km/h", "m/s", "mph", "kn"] }
        QQC2.CheckBox { id: showDeg; text: i18n("Show the unit letter (°C / °F)") }
        SliderSpin { id: refresh; Kirigami.FormData.label: i18n("Refresh every (min):"); minimum: 5; maximum: 180; step: 5 }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("What to show") }
        QQC2.CheckBox { id: showFeels; text: i18n("Feels-like temperature") }
        QQC2.CheckBox { id: showLow; text: i18n("Today's low") }
        QQC2.CheckBox { id: showHigh; text: i18n("Today's high") }
        QQC2.CheckBox { id: showHum; text: i18n("Humidity") }
        QQC2.CheckBox { id: showWind; text: i18n("Wind") }
        QQC2.CheckBox { id: showUpd; text: i18n("Last update time") }
        QQC2.CheckBox { id: showAttr; text: i18n("Data credit (Open-Meteo)") }
        QQC2.CheckBox { id: showFc; text: i18n("Multi-day forecast") }
        SliderSpin { id: fcDays; Kirigami.FormData.label: i18n("Forecast days:"); minimum: 1; maximum: 6; enabled: showFc.checked }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Icons") }
        QQC2.ComboBox {
            id: iconStyle
            Kirigami.FormData.label: i18n("Weather icons:")
            model: [i18n("KDE theme icons"), i18n("Color emoji (needs Noto Color Emoji)"), i18n("Text emoji")]
        }
    }
}
