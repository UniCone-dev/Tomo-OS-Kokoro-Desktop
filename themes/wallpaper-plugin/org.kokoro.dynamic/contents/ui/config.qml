import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page
    property string cfg_Mode
    property bool cfg_Animate
    property int cfg_Intensity
    twinFormLayouts: parentLayout

    QQC2.ComboBox {
        id: modeBox
        Kirigami.FormData.label: "Palette:"
        textRole: "text"; valueRole: "value"
        model: [
            { text: "Follow the time of day", value: "auto" },
            { text: "Day (light)", value: "light" },
            { text: "Night (dark)", value: "dark" }
        ]
        currentIndex: Math.max(0, indexOfValue(page.cfg_Mode))
        onActivated: page.cfg_Mode = currentValue
    }
    QQC2.CheckBox {
        Kirigami.FormData.label: "Motion:"
        text: "Animate orbs, ring and stars"
        checked: page.cfg_Animate
        onToggled: page.cfg_Animate = checked
    }
    QQC2.Slider {
        Kirigami.FormData.label: "Intensity:"
        from: 0; to: 100; stepSize: 5
        value: page.cfg_Intensity
        onMoved: page.cfg_Intensity = value
    }
}
