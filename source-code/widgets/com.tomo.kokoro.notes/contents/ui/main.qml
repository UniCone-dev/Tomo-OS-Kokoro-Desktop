import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import "Kokoro.js" as K

PlasmoidItem {
    id: root

    // The black box fix: do not let Plasma paint its own (dark) frame behind the card.
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    width: 268
    height: 210
    Layout.minimumWidth: 170
    Layout.minimumHeight: 110
    Layout.preferredWidth: 268
    Layout.preferredHeight: 210

    readonly property var cfg: plasmoid.configuration
    readonly property var loc: (cfg.localeOverride && cfg.localeOverride.length > 0) ? Qt.locale(cfg.localeOverride) : Qt.locale()
    readonly property string lang: K.langOf(loc)
    readonly property var nt: K.notesText(lang)
    readonly property string family: cfg.fontFamily.length > 0 ? cfg.fontFamily : Qt.application.font.family
    readonly property color txt: cfg.textColor

    property string stateKind: "idle"       // idle, dirty, saved, error
    property string statusText: ""
    property int shellCounter: 0
    property var pending: ({})

    // ---- run shell commands (used to write / read plain text files) ----
    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            var cb = root.pending[sourceName];
            delete root.pending[sourceName];
            if (cb)
                cb(data["exit code"], data["stdout"], data["stderr"]);
        }
        function run(cmd, cb) {
            var key = cmd + " #" + (root.shellCounter++);
            root.pending[key] = cb;
            connectSource(key);
        }
    }

    function targetPath() {
        var folder = String(cfg.saveFolder).trim();
        if (folder === "")
            folder = "~/Documents/Kokoro Notes";
        var name = String(cfg.fileName).trim();
        if (name === "")
            name = "Note-" + Plasmoid.id + ".txt";
        if (!/\.[A-Za-z0-9]+$/.test(name))
            name += ".txt";
        return folder.replace(/\/+$/, "") + "/" + name;
    }

    function nowText() { return loc.toString(new Date(), loc.timeFormat(Locale.ShortFormat)); }

    function saveTo(path) {
        var cmd = "p=" + K.shq(path) + "; mkdir -p -- \"$(dirname -- \"$p\")\" && printf %s '"
                + K.base64(editor.text) + "' | base64 -d > \"$p\"";
        shell.run(cmd, function (code) {
            if (code === 0) {
                root.stateKind = "saved";
                root.statusText = root.nt.saved + " " + root.nowText();
            } else {
                root.stateKind = "error";
                root.statusText = root.nt.saveError;
            }
        });
    }

    function loadFrom(path) {
        shell.run("cat -- " + K.shq(path), function (code, out) {
            if (code === 0) {
                editor.text = out;
                cfg.noteText = out;
                root.stateKind = "saved";
                root.statusText = root.nt.loaded + " " + root.nowText();
            } else {
                root.stateKind = "error";
                root.statusText = root.nt.saveError;
            }
        });
    }

    function wordCount(t) {
        var m = String(t).trim().match(/\S+/g);
        return m ? m.length : 0;
    }

    Timer {
        id: saveTimer
        interval: 700
        repeat: false
        onTriggered: {
            if (editor.text !== cfg.noteText)
                cfg.noteText = editor.text;
            if (cfg.autoSaveFile)
                root.saveTo(root.targetPath());
        }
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

        HoverHandler { id: hover }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: cfg.padding
            spacing: 5

            RowLayout {
                visible: cfg.showHeader
                Layout.fillWidth: true
                Text { text: "✎"; color: root.txt; opacity: 0.75; font.pixelSize: 13 }
                Text {
                    text: cfg.headerTitle
                    color: root.txt
                    opacity: 0.62
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                    font.family: root.family
                }
                Item { Layout.fillWidth: true }
            }

            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                QQC2.TextArea {
                    id: editor
                    width: parent.width
                    color: root.txt
                    selectionColor: Qt.rgba(root.txt.r, root.txt.g, root.txt.b, 0.28)
                    selectedTextColor: root.txt
                    font.pixelSize: Math.round(cfg.fontSize * cfg.fontScale / 100.0)
                    font.family: root.family
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    readOnly: cfg.lockEditing
                    background: Item {}
                    padding: 2
                    placeholderText: root.nt.placeholder
                    placeholderTextColor: Qt.rgba(root.txt.r, root.txt.g, root.txt.b, 0.45)
                    Component.onCompleted: text = cfg.noteText
                    onTextChanged: {
                        if (activeFocus) {
                            root.stateKind = "dirty";
                            root.statusText = root.nt.unsaved;
                            saveTimer.restart();
                        }
                    }
                }
            }

            Text {
                visible: cfg.showCount
                Layout.alignment: Qt.AlignRight
                text: root.wordCount(editor.text) + " · " + editor.text.length
                color: root.txt
                opacity: 0.5
                font.pixelSize: 9
            }
        }

        // ---- hover toolbar: save / save as / reload ----
        component ToolBtn: Rectangle {
            id: tb
            property string iconName: ""
            property string tip: ""
            signal clicked()
            width: 24
            height: 24
            radius: 12
            color: tbMouse.containsMouse ? Qt.rgba(root.txt.r, root.txt.g, root.txt.b, 0.22) : Qt.rgba(root.txt.r, root.txt.g, root.txt.b, 0.10)
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: tb.iconName
                color: root.txt
            }
            MouseArea {
                id: tbMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tb.clicked()
            }
            QQC2.ToolTip.visible: tbMouse.containsMouse
            QQC2.ToolTip.text: tb.tip
            QQC2.ToolTip.delay: 400
        }

        Row {
            id: tools
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: card.inset + 4
            anchors.rightMargin: card.inset + 6
            spacing: 4
            opacity: (hover.hovered || editor.activeFocus) ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 160 } }

            Rectangle {
                width: 8; height: 8; radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: root.stateKind === "saved" ? "#65C6A3" : (root.stateKind === "dirty" ? "#F2B24C" : (root.stateKind === "error" ? "#E5484D" : "#9AA5B1"))
                QQC2.ToolTip.visible: dotMouse.containsMouse && root.statusText.length > 0
                QQC2.ToolTip.text: root.statusText
                MouseArea { id: dotMouse; anchors.fill: parent; hoverEnabled: true }
            }
            ToolBtn {
                iconName: "document-save"
                tip: i18n("Save now to the note file")
                onClicked: root.saveTo(root.targetPath())
            }
            ToolBtn {
                iconName: "document-save-as"
                tip: i18n("Save as…")
                onClicked: {
                    saveAsLoader.active = true;
                    if (saveAsLoader.item)
                        saveAsLoader.item.open();
                    else {
                        root.stateKind = "error";
                        root.statusText = "QtQuick.Dialogs is not installed";
                    }
                }
            }
            ToolBtn {
                iconName: "view-refresh"
                tip: i18n("Reload from the note file")
                onClicked: root.loadFrom(root.targetPath())
            }
        }
    }

    Loader {
        id: saveAsLoader
        active: false
        source: "SaveAsDialog.qml"
    }
    Connections {
        target: saveAsLoader.item
        ignoreUnknownSignals: true
        function onChosen(path) { root.saveTo(path); }
    }
}
