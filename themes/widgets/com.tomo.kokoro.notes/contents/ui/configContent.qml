import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Kokoro.js" as K

KCM.SimpleKCM {
    id: page

    property alias cfg_fontSize: fontSize.value
    property alias cfg_showHeader: showHeader.checked
    property alias cfg_headerTitle: headerTitle.text
    property alias cfg_lockEditing: lockEditing.checked
    property alias cfg_showCount: showCount.checked
    property alias cfg_autoSaveFile: autoSave.checked
    property alias cfg_saveFolder: saveFolder.text
    property alias cfg_fileName: fileName.text
    property alias cfg_localeOverride: localeField.text

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Note") }
        SliderSpin { id: fontSize; Kirigami.FormData.label: i18n("Text size (px):"); minimum: 8; maximum: 48 }
        QQC2.CheckBox { id: showHeader; text: i18n("Show a title row") }
        QQC2.TextField { id: headerTitle; Kirigami.FormData.label: i18n("Title:"); enabled: showHeader.checked }
        QQC2.CheckBox { id: showCount; text: i18n("Show word / character count") }
        QQC2.CheckBox { id: lockEditing; text: i18n("Lock (read-only, prevents accidental edits)") }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Save as a text file") }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("The note is always kept inside this widget. With auto-save on, it is also written to a plain .txt file a moment after you stop typing. Hover over the note for Save, Save as… and Reload buttons.")
        }
        QQC2.CheckBox { id: autoSave; text: i18n("Auto-save to a .txt file") }
        RowLayout {
            Kirigami.FormData.label: i18n("Folder:")
            QQC2.TextField { id: saveFolder; Layout.fillWidth: true; placeholderText: "~/Documents/Kokoro Notes" }
            QQC2.Button {
                text: i18n("Choose…")
                visible: folderLoader.status === Loader.Ready
                onClicked: folderLoader.item.open()
            }
        }
        QQC2.TextField {
            id: fileName
            Kirigami.FormData.label: i18n("File name:")
            placeholderText: i18n("empty = automatic (Note-<id>.txt)")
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
        QQC2.TextField {
            id: localeField
            Kirigami.FormData.label: i18n("Locale code:")
            placeholderText: i18n("empty = system language")
        }
    }

    Loader { id: folderLoader; source: "FolderPicker.qml" }
    Connections {
        target: folderLoader.item
        ignoreUnknownSignals: true
        function onChosen(path) { saveFolder.text = path; }
    }
}
