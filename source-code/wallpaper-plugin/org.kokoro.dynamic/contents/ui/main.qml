import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root
    KokoroBackground {
        anchors.fill: parent
        timeOfDay: root.configuration.Mode === "auto"
        dark: root.configuration.Mode === "dark"
        animate: root.configuration.Animate
        intensity: root.configuration.Intensity / 100
    }
}
