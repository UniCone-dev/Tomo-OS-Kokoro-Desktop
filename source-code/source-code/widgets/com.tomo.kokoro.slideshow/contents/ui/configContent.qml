import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Kokoro.js" as K

KCM.SimpleKCM {
    id: page

    property alias cfg_folderPath: folderPath.text
    property alias cfg_rotationSeconds: rotation.value
    property alias cfg_transition: transition.currentIndex
    property alias cfg_transitionMs: transitionMs.value
    property alias cfg_order: order.currentIndex
    property alias cfg_fillMode: fillMode.currentIndex
    property alias cfg_pauseOnHover: pauseHover.checked
    property alias cfg_clickToAdvance: clickAdvance.checked
    property alias cfg_wheelToNavigate: wheelNav.checked
    property alias cfg_showCounter: showCounter.checked
    property alias cfg_showCaption: showCaption.checked
    property alias cfg_roundPhoto: roundPhoto.checked
    property alias cfg_localeOverride: localeField.text

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Photos") }
        RowLayout {
            Kirigami.FormData.label: i18n("Folder:")
            QQC2.TextField { id: folderPath; Layout.fillWidth: true; placeholderText: "/home/you/Pictures" }
            QQC2.Button {
                text: i18n("Choose…")
                visible: folderLoader.status === Loader.Ready
                onClicked: folderLoader.item.open()
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("PNG, JPG, JPEG, WEBP, BMP and GIF files directly inside the folder are used. If the Choose button is missing, type the full path (for example /home/you/Pictures).")
        }
        QQC2.ComboBox { id: order; Kirigami.FormData.label: i18n("Order:"); model: [i18n("By file name"), i18n("Random")] }
        QQC2.ComboBox { id: fillMode; Kirigami.FormData.label: i18n("Fit:"); model: [i18n("Fill the frame (crop)"), i18n("Show the whole photo")] }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Slideshow") }
        SliderSpin { id: rotation; Kirigami.FormData.label: i18n("Seconds per photo:"); minimum: 3; maximum: 600 }
        QQC2.ComboBox {
            id: transition
            Kirigami.FormData.label: i18n("Transition:")
            model: [i18n("Fade"), i18n("Slide"), i18n("Fade + slow zoom"), i18n("None")]
        }
        SliderSpin { id: transitionMs; Kirigami.FormData.label: i18n("Transition time (ms):"); minimum: 100; maximum: 3000; step: 100; enabled: transition.currentIndex !== 3 }
        QQC2.CheckBox { id: pauseHover; text: i18n("Pause while the mouse is over the frame") }
        QQC2.CheckBox { id: clickAdvance; text: i18n("Click to show the next photo") }
        QQC2.CheckBox { id: wheelNav; text: i18n("Mouse wheel switches photos") }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Overlays") }
        QQC2.CheckBox { id: showCounter; text: i18n("Show photo counter (3 / 20)") }
        QQC2.CheckBox { id: showCaption; text: i18n("Show file name") }
        QQC2.CheckBox { id: roundPhoto; text: i18n("Round the photo corners (turn off if the photo disappears)") }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Rounded photo corners follow the corner radius in Look and feel (needs the Qt Effects module, otherwise corners stay square).")
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Language") }
        QQC2.ComboBox {
            id: localeBox
            Kirigami.FormData.label: i18n("Interface language:")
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
        QQC2.TextField { id: localeField; Kirigami.FormData.label: i18n("Locale code:"); placeholderText: i18n("empty = system language") }
    }

    Loader { id: folderLoader; source: "FolderPicker.qml" }
    Connections {
        target: folderLoader.item
        ignoreUnknownSignals: true
        function onChosen(path) { folderPath.text = path; }
    }
}
