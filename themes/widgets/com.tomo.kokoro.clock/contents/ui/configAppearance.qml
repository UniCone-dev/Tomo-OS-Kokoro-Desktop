import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_backgroundColor: bgColor.value
    property alias cfg_backgroundColor2: bgColor2.value
    property alias cfg_useGradient: useGradient.checked
    property alias cfg_gradientDirection: gradDir.currentIndex
    property alias cfg_opacity: opacityCtl.value
    property alias cfg_textColor: textColor.value
    property alias cfg_accentColor: accentColor.value
    property alias cfg_textShadow: textShadow.checked
    property alias cfg_cornerRadius: radiusCtl.value
    property alias cfg_borderWidth: borderW.value
    property alias cfg_borderColor: borderColor.value
    property alias cfg_borderOpacity: borderOpacity.value
    property alias cfg_shadowEnabled: shadowOn.checked
    property alias cfg_shadowStrength: shadowCtl.value
    property alias cfg_shineStyle: shineStyle.currentIndex
    property alias cfg_shineStrength: shineCtl.value
    property alias cfg_padding: paddingCtl.value
    property alias cfg_fontScale: fontScale.value
    property alias cfg_autoScale: autoScale.checked
    property string cfg_fontFamily: ""

    // The widget's own default look ("AI Partner OS" style)
    readonly property var defaults: {
        "backgroundColor": "#FFFFFF",
        "backgroundColor2": "#F3EDEE",
        "useGradient": true,
        "gradientDirection": 2,
        "opacity": 92,
        "textColor": "#34343B",
        "accentColor": "#5AAEF0",
        "textShadow": false,
        "cornerRadius": 22,
        "borderWidth": 1,
        "borderColor": "#FFFFFF",
        "borderOpacity": 70,
        "shadowEnabled": true,
        "shadowStrength": 30,
        "shineStyle": 3,
        "shineStrength": 45,
        "padding": 14,
        "fontScale": 100,
        "autoScale": true
}

    readonly property var presets: [
        {name: i18n("AI Partner OS (default look)"), values: defaults},
        {name: i18n("Frosted White"), values: {backgroundColor: "#FFFFFF", backgroundColor2: "#EAF1F8", useGradient: true, gradientDirection: 2, opacity: 80, textColor: "#2F3B4A", accentColor: "#5AAEF0", borderColor: "#FFFFFF", borderOpacity: 80, shineStyle: 3, shineStrength: 55}},
        {name: i18n("Sakura Pink"), values: {backgroundColor: "#FFE3EE", backgroundColor2: "#FFC6DC", useGradient: true, gradientDirection: 2, opacity: 92, textColor: "#6B3A55", accentColor: "#F48FB1", borderColor: "#FFFFFF", borderOpacity: 75, shineStyle: 3, shineStrength: 50}},
        {name: i18n("Mint Fresh"), values: {backgroundColor: "#D9F7EA", backgroundColor2: "#A8E6CF", useGradient: true, gradientDirection: 2, opacity: 92, textColor: "#2C5A4B", accentColor: "#F5799F", borderColor: "#FFFFFF", borderOpacity: 75, shineStyle: 3, shineStrength: 50}},
        {name: i18n("Lavender Dream"), values: {backgroundColor: "#E9E1FF", backgroundColor2: "#CDBEFF", useGradient: true, gradientDirection: 2, opacity: 92, textColor: "#4B3F72", accentColor: "#9B7BFF", borderColor: "#FFFFFF", borderOpacity: 75, shineStyle: 3, shineStrength: 50}},
        {name: i18n("Sunset Peach"), values: {backgroundColor: "#FFE6D5", backgroundColor2: "#FFC2A3", useGradient: true, gradientDirection: 0, opacity: 92, textColor: "#6A3B2A", accentColor: "#FF7E5F", borderColor: "#FFFFFF", borderOpacity: 70, shineStyle: 3, shineStrength: 45}},
        {name: i18n("Ocean Blue"), values: {backgroundColor: "#7CC8F5", backgroundColor2: "#3F8FE0", useGradient: true, gradientDirection: 0, opacity: 96, textColor: "#0F3552", accentColor: "#FFFFFF", borderColor: "#FFFFFF", borderOpacity: 45, shineStyle: 3, shineStrength: 45}},
        {name: i18n("Midnight Glass"), values: {backgroundColor: "#1E2235", backgroundColor2: "#2F3550", useGradient: true, gradientDirection: 2, opacity: 86, textColor: "#E8EBFF", accentColor: "#7AA2F7", borderColor: "#FFFFFF", borderOpacity: 18, shineStyle: 3, shineStrength: 22}},
        {name: i18n("Clear (no card, text only)"), values: {backgroundColor: "#FFFFFF", backgroundColor2: "#FFFFFF", useGradient: false, opacity: 0, textColor: "#FFFFFF", accentColor: "#FFFFFF", borderWidth: 0, shadowEnabled: false, shineStyle: 0, textShadow: true}}
    ]

    function apply(v) {
        if (v.backgroundColor !== undefined) bgColor.value = v.backgroundColor;
        if (v.backgroundColor2 !== undefined) bgColor2.value = v.backgroundColor2;
        if (v.useGradient !== undefined) useGradient.checked = v.useGradient;
        if (v.gradientDirection !== undefined) gradDir.currentIndex = v.gradientDirection;
        if (v.opacity !== undefined) opacityCtl.value = v.opacity;
        if (v.textColor !== undefined) textColor.value = v.textColor;
        if (v.accentColor !== undefined) accentColor.value = v.accentColor;
        if (v.textShadow !== undefined) textShadow.checked = v.textShadow;
        if (v.cornerRadius !== undefined) radiusCtl.value = v.cornerRadius;
        if (v.borderWidth !== undefined) borderW.value = v.borderWidth;
        if (v.borderColor !== undefined) borderColor.value = v.borderColor;
        if (v.borderOpacity !== undefined) borderOpacity.value = v.borderOpacity;
        if (v.shadowEnabled !== undefined) shadowOn.checked = v.shadowEnabled;
        if (v.shadowStrength !== undefined) shadowCtl.value = v.shadowStrength;
        if (v.shineStyle !== undefined) shineStyle.currentIndex = v.shineStyle;
        if (v.shineStrength !== undefined) shineCtl.value = v.shineStrength;
        if (v.padding !== undefined) paddingCtl.value = v.padding;
        if (v.fontScale !== undefined) fontScale.value = v.fontScale;
        if (v.autoScale !== undefined) autoScale.checked = v.autoScale;
    }

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Quick start") }
        QQC2.ComboBox {
            id: presetBox
            Kirigami.FormData.label: i18n("Style preset:")
            model: page.presets.map(function (p) { return p.name; })
            currentIndex: -1
            displayText: currentIndex < 0 ? i18n("Choose a preset…") : currentText
            onActivated: page.apply(page.presets[currentIndex].values)
        }
        QQC2.Button {
            text: i18n("Reset to the default look")
            icon.name: "edit-undo"
            onClicked: { page.apply(page.defaults); presetBox.currentIndex = -1; }
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colors") }
        ColorField { id: bgColor; Kirigami.FormData.label: i18n("Background:") }
        QQC2.CheckBox { id: useGradient; text: i18n("Use a gradient") }
        ColorField { id: bgColor2; Kirigami.FormData.label: i18n("Gradient end color:"); enabled: useGradient.checked }
        QQC2.ComboBox {
            id: gradDir
            Kirigami.FormData.label: i18n("Gradient direction:")
            enabled: useGradient.checked
            model: [i18n("Top to bottom"), i18n("Left to right"), i18n("Diagonal")]
        }
        SliderSpin { id: opacityCtl; Kirigami.FormData.label: i18n("Card opacity (%):"); minimum: 0; maximum: 100 }
        ColorField { id: textColor; Kirigami.FormData.label: i18n("Text:") }
        ColorField { id: accentColor; Kirigami.FormData.label: i18n("Accent:") }
        QQC2.CheckBox { id: textShadow; text: i18n("Soft shadow behind text (for transparent cards)") }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Shape and border") }
        SliderSpin { id: radiusCtl; Kirigami.FormData.label: i18n("Corner radius (px):"); minimum: 0; maximum: 60 }
        SliderSpin { id: borderW; Kirigami.FormData.label: i18n("Border width (px):"); minimum: 0; maximum: 8 }
        ColorField { id: borderColor; Kirigami.FormData.label: i18n("Border color:"); enabled: borderW.value > 0 }
        SliderSpin { id: borderOpacity; Kirigami.FormData.label: i18n("Border opacity (%):"); minimum: 0; maximum: 100; enabled: borderW.value > 0 }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Shine and shadow") }
        QQC2.ComboBox {
            id: shineStyle
            Kirigami.FormData.label: i18n("Shine:")
            model: [i18n("None"), i18n("Soft gloss (top highlight)"), i18n("Glass streaks (diagonal)"), i18n("Gloss + streaks")]
        }
        SliderSpin { id: shineCtl; Kirigami.FormData.label: i18n("Shine strength (%):"); minimum: 0; maximum: 100; enabled: shineStyle.currentIndex > 0 }
        QQC2.CheckBox { id: shadowOn; text: i18n("Drop shadow") }
        SliderSpin { id: shadowCtl; Kirigami.FormData.label: i18n("Shadow strength (%):"); minimum: 0; maximum: 100; enabled: shadowOn.checked }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Spacing and text") }
        SliderSpin { id: paddingCtl; Kirigami.FormData.label: i18n("Inner spacing (px):"); minimum: 0; maximum: 48 }
        QQC2.ComboBox {
            id: fontBox
            Kirigami.FormData.label: i18n("Font:")
            model: [i18n("System default")].concat(Qt.fontFamilies())
            currentIndex: { var i = model.indexOf(page.cfg_fontFamily); return i < 0 ? 0 : i; }
            onActivated: page.cfg_fontFamily = currentIndex === 0 ? "" : currentText
        }
        QQC2.CheckBox { id: autoScale; text: i18n("Scale text with the widget size") }
        SliderSpin { id: fontScale; Kirigami.FormData.label: i18n("Text scale (%):"); minimum: 50; maximum: 250; step: 5 }
    }
}
