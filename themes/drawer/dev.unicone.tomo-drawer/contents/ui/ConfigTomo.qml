// SPDX-License-Identifier: MIT
// Tomo Drawer - settings page "Look & Behaviour"
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_themeId:           themeBox.currentIndex
    property alias cfg_uiStyle:           styleBox.currentIndex
    property alias cfg_sakura:            sakura.checked
    property alias cfg_animationStyle:    animBox.currentIndex
    property alias cfg_showWorkspaces:    showWorkspaces.checked
    property alias cfg_overviewEnabled:   overviewEnabled.checked
    property alias cfg_closeOnDesktopSwitch: closeOnSwitch.checked
    property alias cfg_launcherFirst:     launcherFirst.currentIndex
    property alias cfg_closeOnBackgroundClick: closeOnBg.checked
    property alias cfg_layoutStyle:       layoutBox.currentIndex
    property alias cfg_showCategories:    categoriesBox.checked
    property alias cfg_backgroundBlur:    blur.value
    property alias cfg_imageAdaptive:     imageAdaptive.checked
    property alias cfg_backgroundDim:     dim.value
    property alias cfg_edgeHandleEnabled: edgeEnabled.checked
    property alias cfg_edgeHandleSide:    sideBox.currentIndex
    property alias cfg_edgeHandleOffset:  offset.value

    Kirigami.FormLayout {
        ComboBox {
            id: styleBox
            Kirigami.FormData.label: i18n("Style:")
            model: [i18n("Simple"), i18n("Kawaii (Japanese style)")]
        }
        CheckBox {
            id: sakura
            enabled: styleBox.currentIndex === 1
            text: i18n("Falling sakura petals")
        }

        ComboBox {
            id: themeBox
            Kirigami.FormData.label: i18n("Theme:")
            model: [i18n("Tomo Light"), i18n("Tomo Dark"), i18n("Tomo Glass"), i18n("Tomo Pastel"), i18n("Follow Plasma theme (default)")]
        }
        Label {
            text: i18n("Background type, image, colour and opacity are under \"General\".")
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Background image blur:")
            Slider { id: blur; from: 0; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            Label { text: Math.round(blur.value) }
        }

        CheckBox {
            id: imageAdaptive
            Kirigami.FormData.label: i18n("Image colours:")
            text: i18n("Adapt text, cards and accent colour to the background image")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Image darkening:")
            Slider { id: dim; from: 0; to: 80; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            Label { text: Math.round(dim.value) + "%" }
        }

        Item { Kirigami.FormData.isSection: true }

        ComboBox {
            id: animBox
            Kirigami.FormData.label: i18n("Open animation:")
            model: [i18n("Slide up from bottom (Android)"), i18n("Zoom and fade (GNOME)"),
                    i18n("Slide in from the left"), i18n("Slide in from the right"),
                    i18n("Slide down from the top"), i18n("Fade only")]
        }
        ComboBox {
            id: layoutBox
            Kirigami.FormData.label: i18n("Layout:")
            model: [i18n("GNOME - one scrolling grid"),
                    i18n("Android - pages: favorites, then one page per category"),
                    i18n("Android - pages with a favorites dock"),
                    i18n("Android - A-Z list with letter rail"),
                    i18n("Android - pages of category folders")]
        }
        CheckBox {
            id: categoriesBox
            Kirigami.FormData.label: i18n("Apps:")
            text: i18n("Group apps in categories (off = all apps, drag one app onto another to make a group)")
        }
        CheckBox {
            id: showWorkspaces
            Kirigami.FormData.label: i18n("Overview:")
            text: i18n("Show virtual desktops strip (with + button)")
        }
        CheckBox {
            id: overviewEnabled
            text: i18n("Windows overview: big desktop tabs + the windows of the desktop below (drag a window onto another tab to move it)")
        }
        ComboBox {
            id: launcherFirst
            enabled: overviewEnabled.checked
            Kirigami.FormData.label: i18n("Super key / launcher button:")
            model: [i18n("1st press: windows overview, 2nd: apps, 3rd: close"),
                    i18n("1st press: apps, 2nd: windows overview, 3rd: close")]
        }
        CheckBox {
            id: closeOnSwitch
            Kirigami.FormData.label: i18n("Desktop switch:")
            text: i18n("Close the drawer automatically when I switch to another virtual desktop (recommended: it opens instantly on the new desktop)")
        }
        CheckBox {
            id: closeOnBg
            Kirigami.FormData.label: i18n("Closing:")
            text: i18n("Also close when clicking an empty area (Super, Esc, launching an app or picking a desktop/window always close it)")
        }

        Item { Kirigami.FormData.isSection: true }

        CheckBox {
            id: edgeEnabled
            Kirigami.FormData.label: i18n("Edge handle:")
            text: i18n("Enable (press and drag the small arrow inward to open the drawer from the side)")
        }
        ComboBox {
            id: sideBox
            enabled: edgeEnabled.checked
            Kirigami.FormData.label: i18n("Screen side:")
            model: [i18n("Left"), i18n("Right")]
        }
        RowLayout {
            enabled: edgeEnabled.checked
            Kirigami.FormData.label: i18n("Vertical position:")
            Slider { id: offset; from: 0; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            Label { text: Math.round(offset.value) + "%" }
        }
    }
}
