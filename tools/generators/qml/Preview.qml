// Mock desktop used only to render preview images of the Global Theme (not shipped).
import QtQuick
Item {
    id: root; width: 1280; height: 720
    property bool dark: false
    readonly property color win: dark ? "#232836" : "#E6EBF4"
    readonly property color fg: dark ? "#C3CBE2" : "#56617D"
    readonly property color card: dark ? "#2B3142" : "#F3F6FC"
    readonly property color h1: dark ? "#4B8F82" : "#B7ECD6"
    readonly property color h2: dark ? "#3A7469" : "#97DCC0"
    readonly property color hfg: dark ? "#EAFFF7" : "#2C5A4B"
    KokoroBackground { anchors.fill: parent; dark: root.dark; timeOfDay: false }

    component Titlebar: Rectangle {
        property string label: ""
        width: parent.width; height: 42; radius: 20
        gradient: Gradient { GradientStop { position: 0; color: root.h1 } GradientStop { position: 1; color: root.h2 } }
        Rectangle { y: 22; width: parent.width; height: 20; gradient: parent.gradient }
        Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.label; font.pixelSize: 16; font.weight: Font.Bold; color: root.hfg }
        Row { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Rectangle { width: 24; height: 24; radius: 12; border.width: 1.5; border.color: "#AAFFFFFF"; gradient: Gradient { GradientStop { position: 0; color: "#FFE27A" } GradientStop { position: 1; color: "#F5BC2F" } } Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: "white" } }
            Rectangle { width: 24; height: 24; radius: 12; border.width: 1.5; border.color: "#AAFFFFFF"; gradient: Gradient { GradientStop { position: 0; color: "#8BE0B0" } GradientStop { position: 1; color: "#4DBF86" } } Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 2; color: "transparent"; border.width: 2; border.color: "white" } }
            Rectangle { width: 24; height: 24; radius: 12; border.width: 1.5; border.color: "#AAFFFFFF"; gradient: Gradient { GradientStop { position: 0; color: "#FF8A8F" } GradientStop { position: 1; color: "#EE4F58" } } Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 12; font.bold: true } }
        }
    }

    Rectangle { x: 120; y: 110; width: 700; height: 430; radius: 22; color: root.win; border.width: 1; border.color: root.dark ? "#18FFFFFF" : "#40FFFFFF"
        Titlebar { label: "" }
        Rectangle { x: 18; y: 62; width: 190; height: 350; radius: 18; color: root.card
            Column { x: 14; y: 16; spacing: 12
                Repeater { model: ["Appearance", "Window Behavior", "Notifications", "Power", "Network"]
                    Rectangle { width: 162; height: 38; radius: 14; color: index === 0 ? "#7C86D6" : "transparent"
                        Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.pixelSize: 15; color: index === 0 ? "white" : root.fg } } } } }
        Column { x: 228; y: 62; spacing: 14
            Repeater { model: 3
                Rectangle { width: 450; height: 104; radius: 20; color: root.card
                    Rectangle { x: 20; y: 20; width: 64; height: 64; radius: 20; gradient: Gradient { GradientStop { position: 0; color: ["#F6B8C6", "#86CBDD", "#F4CD7E"][index] } GradientStop { position: 1; color: ["#E88CA3", "#4E9BBF", "#E5A04C"][index] } } }
                    Rectangle { x: 104; y: 28; width: 190; height: 12; radius: 6; color: root.fg; opacity: 0.8 }
                    Rectangle { x: 104; y: 54; width: 290; height: 9; radius: 4.5; color: root.fg; opacity: 0.35 }
                    Rectangle { x: 104; y: 72; width: 220; height: 9; radius: 4.5; color: root.fg; opacity: 0.25 }
                    Rectangle { x: 372; y: 32; width: 56; height: 30; radius: 15; color: "#7C86D6"; Rectangle { x: 28; y: 3; width: 24; height: 24; radius: 12; color: "white" } } } } }
    }
    Rectangle { x: 700; y: 190; width: 420; height: 290; radius: 22; color: root.win
        Titlebar { label: "" }
        Grid { x: 24; y: 66; columns: 4; spacing: 22
            Repeater { model: ["dolphin", "librewolf", "kate", "konsole", "krita", "okular", "ark", "spectacle"]
                Image { source: "icons/" + modelData + ".png"; width: 72; height: 72; smooth: true } } }
    }
    // dock
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; width: dockRow.width + 36; height: 76; radius: 28
        color: root.dark ? "#CC232836" : "#CCE6EBF4"; border.width: 1; border.color: root.dark ? "#22FFFFFF" : "#88FFFFFF"
        Row { id: dockRow; anchors.centerIn: parent; spacing: 12
            Repeater { model: ["start-here-kde", "dolphin", "librewolf", "keepassxc", "libreoffice-writer", "libreoffice-calc", "krita", "systemsettings"]
                Image { source: "icons/" + modelData + ".png"; width: 54; height: 54; smooth: true } } } }
    // clock widget
    Rectangle { x: 1010; y: 36; width: 230; height: 118; radius: 26; color: root.dark ? "#B8232836" : "#CCE6EBF4"
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: "15:06"; font.pixelSize: 54; font.weight: Font.Light; color: root.fg }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 82; text: "Friday, 20 March"; font.pixelSize: 16; color: root.fg; opacity: 0.7 } }
}
