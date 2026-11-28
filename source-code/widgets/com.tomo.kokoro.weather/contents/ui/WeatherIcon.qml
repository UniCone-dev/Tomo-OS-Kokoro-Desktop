import QtQuick
import org.kde.kirigami as Kirigami
import "Kokoro.js" as K

// style 0 = KDE theme icons, 1 = color emoji, 2 = text emoji (default font)
Item {
    id: ic
    property int idx: 3
    property bool isDay: true
    property int style: 0
    property real size: 40
    implicitWidth: size
    implicitHeight: size

    Kirigami.Icon {
        anchors.fill: parent
        visible: ic.style === 0
        source: K.iconFor(ic.idx, ic.isDay)
    }
    Text {
        anchors.centerIn: parent
        visible: ic.style !== 0
        text: K.emojiFor(ic.idx, ic.isDay)
        font.pixelSize: Math.round(ic.size * 0.78)
        font.family: ic.style === 1 ? "Noto Color Emoji" : Qt.application.font.family
    }
}
