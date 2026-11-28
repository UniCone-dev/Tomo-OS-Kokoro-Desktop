import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Hex field + swatch that opens a palette of soft pastel colors.
RowLayout {
    id: field
    property string value: "#FFFFFF"
    spacing: 6

    readonly property var swatches: [
        "#FFFFFF", "#F6F1F1", "#EAF1F8", "#D9F7EA", "#CFE9FB", "#E9E1FF", "#FFE3EE", "#FFE6D5",
        "#FFF3C4", "#B9E4FF", "#A8E6CF", "#CDBEFF", "#FFC6DC", "#FFC2A3", "#7CC8F5", "#5BB4EC",
        "#3F8FE0", "#F48FB1", "#9B7BFF", "#F5799F", "#65C6A3", "#FF7E5F", "#34343B", "#17465B",
        "#34566A", "#2F3B4A", "#6B3A55", "#4B3F72", "#2C5A4B", "#1E2235", "#E8EBFF", "#000000"
    ]

    function normalized(t) {
        var s = String(t).trim();
        if (s.charAt(0) !== "#")
            s = "#" + s;
        return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s) ? s.toUpperCase() : "";
    }

    onValueChanged: if (hex.text !== value) hex.text = value

    QQC2.TextField {
        id: hex
        Layout.preferredWidth: 100
        text: field.value
        maximumLength: 9
        onEditingFinished: {
            var n = field.normalized(text);
            if (n.length > 0)
                field.value = n;
            else
                text = field.value;
        }
    }

    Rectangle {
        Layout.preferredWidth: 32
        Layout.preferredHeight: 26
        radius: 6
        color: field.normalized(field.value).length > 0 ? field.value : "#FFFFFF"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.35)

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: popup.opened ? popup.close() : popup.open()
        }
    }

    QQC2.Popup {
        id: popup
        x: 0
        y: field.height + 4
        padding: 8
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside
        contentItem: GridLayout {
            columns: 8
            rowSpacing: 6
            columnSpacing: 6
            Repeater {
                model: field.swatches
                delegate: Rectangle {
                    required property string modelData
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 13
                    color: modelData
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.3)
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            field.value = parent.modelData;
                            popup.close();
                        }
                    }
                }
            }
        }
    }
}
