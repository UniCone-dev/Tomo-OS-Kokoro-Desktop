import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Content")
        icon: "preferences-desktop-locale"
        source: "configContent.qml"
    }
    ConfigCategory {
        name: i18n("Look and feel")
        icon: "preferences-desktop-theme"
        source: "configAppearance.qml"
    }
}
