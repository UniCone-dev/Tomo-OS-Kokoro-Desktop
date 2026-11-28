/***************************************************************************
 *   Copyright (C) 2014 by Weng Xuetian <wengxt@gmail.com>
 *   Copyright (C) 2013-2017 by Eike Hein <hein@kde.org>                   *
 *                                                                         *
 *   This program is free software; you can redistribute it and/or modify  *
 *   it under the terms of the GNU General Public License as published by  *
 *   the Free Software Foundation; either version 2 of the License, or     *
 *   (at your option) any later version.                                   *
 *                                                                         *
 *   This program is distributed in the hope that it will be useful,       *
 *   but WITHOUT ANY WARRANTY; without even the implied warranty of        *
 *   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the         *
 *   GNU General Public License for more details.                          *
 *                                                                         *
 *   You should have received a copy of the GNU General Public License     *
 *   along with this program; if not, write to the                         *
 *   Free Software Foundation, Inc.,                                       *
 *   51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA .        *
 ***************************************************************************/

import QtQuick
import QtQuick.Controls

import org.kde.plasma.plasmoid
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import org.kde.taskmanager as TaskManager

import "../code/tools.js" as Tools

Kicker.DashboardWindow {
    
    id: root

    // keyEventProxy: searchField
    backgroundColor: "transparent"

    readonly property bool searching: searchField.text != ""

    readonly property int contentMargin: Math.max(Kirigami.Units.iconSizes.huge, height * .12)

    // TODO: remove this and all focus debug rectangles
    property bool debugFocus: false
    
    function colorWithAlpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha)
    }

    // ---------------------------------------------------------------------
    // Tomo Drawer: open/close animation state
    // ---------------------------------------------------------------------
    // 0 = Android (slides up from the bottom), 1 = GNOME (zoom + fade)
    readonly property int animStyle: plasmoid.configuration.animationStyle
    readonly property bool animEnabled: !plasmoid.configuration.disableAnimations
    readonly property int animDuration: Math.round(320 / Math.max(0.1, plasmoid.configuration.animationSpeedMultiplier))

    property real progress: animEnabled ? 0 : 1
    property bool closing: false
    // "bottom" (normal), or "left"/"right" when opened with the edge handle
    property string openEdge: "bottom"

    // What the drawer shows: 0 = apps, 1 = windows overview (big desktop tabs + the windows below them)
    property int mode: 0
    readonly property bool overviewMode: mode === 1 && plasmoid.configuration.overviewEnabled
    // Super key / launcher button:  first press -> firstMode, second press -> the other one, third press -> close
    readonly property int firstMode: plasmoid.configuration.launcherFirst === 1 ? 0 : 1

    // ---- virtual desktop switching ------------------------------------------------------------
    // The drawer window stays visible on every desktop. Without this, after switching desktops the first press of
    // the launcher only CLOSED the old drawer (with its animation) and a second press was needed -> "late opening".
    //  * option on (default): the drawer closes by itself the moment the desktop changes
    //  * option off: it stays open on the new desktop, and the launcher button re-opens it fresh right there
    // Switches started by the drawer itself (tab click in the overview, dropping an app on a tab) are ignored.
    property var openedOn: ""
    readonly property TaskManager.VirtualDesktopInfo vdInfo: TaskManager.VirtualDesktopInfo {
        id: rootVdi
        onCurrentDesktopChanged: root.desktopSwitched()
    }

    function noteInternalSwitch() { internalSwitchTimer.restart(); }

    function desktopSwitched() {
        if (!visible) return;
        if (internalSwitchTimer.running) { openedOn = rootVdi.currentDesktop; return; }
        if (plasmoid.configuration.closeOnDesktopSwitch) {
            openAnim.stop();
            closeAnim.stop();
            closing = false;
            toggle();                       // hide at once, no animation
        }
    }

    function openFrom(edge) {
        if (visible || closing) return;
        openEdge = edge;
        mode = 0;
        toggle();
    }

    function openWith(m) {
        if (closing) {                       // pressed again while it was closing: just open it again
            closeAnim.stop();
            closing = false;
            mode = m;
            openAnim.from = progress;
            openAnim.restart();
            return;
        }
        mode = m;
        if (!visible) {
            openEdge = "bottom";
            toggle();
        }
    }

    // Called by the Super key and the launcher button (panel icon)
    function cycle() {
        if (visible && !closing && String(openedOn) !== String(rootVdi.currentDesktop)) {
            // left open on another desktop (auto-close is off): open it freshly here instead of closing it
            openedOn = rootVdi.currentDesktop;
            mode = plasmoid.configuration.overviewEnabled ? firstMode : 0;
            if (animEnabled) { progress = 0; openAnim.restart(); }
            return;
        }
        if (!plasmoid.configuration.overviewEnabled) { animatedToggle(); return; }
        if (!visible || closing) {
            openWith(firstMode);
        } else if (mode === firstMode) {
            mode = 1 - firstMode;
        } else {
            animatedToggle();
        }
    }

    // opens the settings window of this widget (the work is done by the compact representation)
    function openSettings() {
        if (visualParent && visualParent.openSettings) visualParent.openSettings();
    }

    // plain open / close (used when an app is launched, a window is picked, Esc ...)
    function animatedToggle() {
        if (visible && !closing) {
            if (!animEnabled) { toggle(); return; }
            closing = true;
            openAnim.stop();
            closeAnim.from = progress;
            closeAnim.start();
        } else if (!visible) {
            mode = 0;
            toggle();
        }
    }

    onOverviewModeChanged: {
        if (!visible) return;
        if (overviewMode) rootMouseArea.forceActiveFocus(); else content.forceActiveFocus();
    }

    // DashboardWindow's default property only accepts Items, so animations are held in properties
    readonly property NumberAnimation openAnimation: NumberAnimation {
        id: openAnim
        target: root; property: "progress"
        from: 0; to: 1
        duration: root.animDuration
        easing.type: Easing.OutCubic
    }
    readonly property NumberAnimation closeAnimation: NumberAnimation {
        id: closeAnim
        target: root; property: "progress"
        to: 0
        duration: Math.round(root.animDuration * 0.75)
        easing.type: Easing.InCubic
        onFinished: {
            root.closing = false;
            root.toggle();
        }
    }

    // Vertical layout: [workspace strip] [search] [apps grid] [system actions]
    readonly property bool showStrip: plasmoid.configuration.showWorkspaces || overviewMode
    readonly property real stripHeight: overviewMode ? Math.min(height * 0.3, Kirigami.Units.gridUnit * 15)
                                                     : (showStrip ? Math.min(height * 0.2, Kirigami.Units.gridUnit * 11) : 0)
    readonly property real stripTopY: Kirigami.Units.gridUnit * 2.5
    readonly property real searchTopY: showStrip ? stripTopY + stripHeight + Kirigami.Units.gridUnit
                                                 : (contentMargin / 2) - (searchField.height / 2)
    readonly property real contentTopY: showStrip ? searchTopY + searchField.height + Kirigami.Units.gridUnit
                                                  : contentMargin

    onVisibleChanged: {
        if (visible) {
            closing = false;
            openedOn = rootVdi.currentDesktop;
            if (animEnabled) { progress = 0; openAnim.restart(); } else { progress = 1; }
            // Set favorites here to ensure system actions are available
            systemFavoritesModel.favorites = plasmoid.configuration.favoriteSystemActions;
        } else {
            openEdge = "bottom";
            progress = animEnabled ? 0 : 1;
            reset();
        }
    }

    onSearchingChanged: {
        if (!searching) {
            reset();
        }
    }

    onKeyEscapePressed: {
        if (searching) {
            searchField.text = "";
        } else {
            root.leave();
        }
    }

    function leave() {
        if (!searching && !content.item.isAtRoot) {
            content.item.tryExitDirectory();
        } else {
            root.animatedToggle();
        }
    }

    function reset() {
        searchField.text = "";
        // appsGridView.returnToRootDirectory(false);
        content.focus = true;
    }

    function openActionMenu(x, y, actionList = undefined) {
        actionMenu.actionList = actionList ? actionList : drawerMenu();
        actionMenu.open(x, y);
    }

    // ---- right-click menu of the drawer itself (layout, look, settings)
    function drawerMenu() {
        const c = plasmoid.configuration;
        const layoutNames = [i18n("GNOME - scrolling grid"),
                             i18n("Android - pages (favorites + categories)"),
                             i18n("Android - pages + dock"),
                             i18n("Android - A-Z list"),
                             i18n("Android - category folder pages")];
        const themeNames = [i18n("Tomo Light"), i18n("Tomo Dark"), i18n("Tomo Glass"), i18n("Tomo Pastel"), i18n("Follow Plasma")];
        const list = [
            { text: i18n("Layout"), icon: "view-grid",
              subActions: layoutNames.map((t, i) => ({ text: t, checkable: true, checked: c.layoutStyle === i,
                                                       actionId: "_tomo_set", actionArgument: { key: "layoutStyle", v: i } })) },
            { text: i18n("Group apps in categories"), icon: "folder-open", checkable: true, checked: c.showCategories,
              actionId: "_tomo_toggle", actionArgument: { key: "showCategories" } },
            { text: i18n("Virtual desktops strip"), icon: "preferences-desktop", checkable: true, checked: c.showWorkspaces,
              actionId: "_tomo_toggle", actionArgument: { key: "showWorkspaces" } },
            { text: i18n("Windows overview (Super key)"), icon: "window-duplicate",
              subActions: [
                  { text: i18n("Enabled"), checkable: true, checked: c.overviewEnabled,
                    actionId: "_tomo_toggle", actionArgument: { key: "overviewEnabled" } },
                  { text: i18n("1st press: windows, 2nd: apps, 3rd: close"), checkable: true, checked: c.launcherFirst === 0,
                    actionId: "_tomo_set", actionArgument: { key: "launcherFirst", v: 0 } },
                  { text: i18n("1st press: apps, 2nd: windows, 3rd: close"), checkable: true, checked: c.launcherFirst === 1,
                    actionId: "_tomo_set", actionArgument: { key: "launcherFirst", v: 1 } } ] },
            { text: i18n("Close when switching desktop"), icon: "window-close", checkable: true, checked: c.closeOnDesktopSwitch,
              actionId: "_tomo_toggle", actionArgument: { key: "closeOnDesktopSwitch" } },
            { text: i18n("Theme"), icon: "preferences-desktop-theme-global",
              subActions: themeNames.map((t, i) => ({ text: t, checkable: true, checked: c.themeId === i,
                                                      actionId: "_tomo_set", actionArgument: { key: "themeId", v: i } })) },
            { text: i18n("Style"), icon: "preferences-desktop-color",
              subActions: [i18n("Simple"), i18n("Kawaii (Japanese style)")].map((t, i) => ({
                  text: t, checkable: true, checked: c.uiStyle === i,
                  actionId: "_tomo_set", actionArgument: { key: "uiStyle", v: i } })) }
        ];
        if (c.uiStyle === 1) {
            list.push({ text: i18n("Falling sakura petals"), icon: "weather-snow", checkable: true, checked: c.sakura,
                        actionId: "_tomo_toggle", actionArgument: { key: "sakura" } });
        }
        list.push({ type: "separator" });
        list.push({ text: i18n("Background image..."), icon: "preferences-desktop-wallpaper", actionId: "_tomo_config" });
        list.push({ text: i18n("Configure Tomo Drawer..."), icon: "configure", actionId: "_tomo_config" });
        return list;
    }

    function handleDrawerAction(id, arg) {
        const c = plasmoid.configuration;
        if (id === "_tomo_set") {
            c[arg.key] = arg.v;
        } else if (id === "_tomo_toggle") {
            c[arg.key] = !c[arg.key];
        } else if (id === "_tomo_config") {
            root.animatedToggle();
            configTimer.restart();
        }
    }

    mainItem: MouseArea {
        id: rootMouseArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        LayoutMirroring.enabled: Qt.application.layoutDirection == Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        // hoverEnabled: true

        ActionMenu {
            id: actionMenu
            // visualParent: rootMouseArea
            onActionClicked: function (actionId, actionArgument) {
                if (actionId.indexOf("_tomo_") === 0) {
                    root.handleDrawerAction(actionId, actionArgument);
                    return;
                }
                var closeRequested = Tools.triggerAction(plasmoid, null, -1, actionId, actionArgument);
                if (closeRequested) {
                    root.animatedToggle();
                }
            }
        }

        // set while the drawer itself switches the desktop (so that this does not auto-close it)
        Timer { id: internalSwitchTimer; interval: 1500 }

        // opens the settings window after the drawer has finished closing
        Timer {
            id: configTimer
            interval: 450
            onTriggered: root.openSettings()
        }

        onReleased: function (mouse) {
            mouse.accepted = true;
            if (mouse.button == Qt.RightButton) {
                if (!searching) {
                    root.openActionMenu(mouse.x, mouse.y);
                }
            } else if (plasmoid.configuration.closeOnBackgroundClick) {
                // GNOME-like: by default an empty-area click does NOT close the drawer
                // (close with Super / Esc / launching an app / picking a desktop or window)
                root.leave();
            }
        }

        // Backdrop fades in/out independently of the sliding content
        Loader {
            id: backgroundLoader
            anchors.fill: parent
            opacity: Math.min(1, root.progress * 1.4)
            sourceComponent: TomoBackground {
                progress: root.progress
            }
        }

        // Kawaii style: falling sakura petals behind the content
        Loader {
            anchors.fill: parent
            active: plasmoid.configuration.uiStyle === 1 && plasmoid.configuration.sakura
                    && !plasmoid.configuration.disableAnimations && root.visible
            opacity: root.progress
            sourceComponent: TomoPetals {}
        }

        // Everything below slides / zooms / fades as one stage
        Item {
            id: stage
            anchors.fill: parent

            opacity: Math.min(1, root.progress * 1.6)
            // 0 slide up (Android)  1 zoom (GNOME)  2 slide from left  3 slide from right
            // 4 slide down from top  5 fade only        (the edge handle always slides from its side)
            x: root.openEdge === "left"  ? -(1 - root.progress) * root.width
             : root.openEdge === "right" ?  (1 - root.progress) * root.width
             : root.animStyle === 2 ? -(1 - root.progress) * root.width
             : root.animStyle === 3 ?  (1 - root.progress) * root.width : 0
            y: (root.openEdge === "bottom" && root.animStyle === 0) ? (1 - root.progress) * root.height * 0.9
             : (root.openEdge === "bottom" && root.animStyle === 4) ? -(1 - root.progress) * root.height * 0.9 : 0
            scale: root.animStyle === 1 ? 0.92 + 0.08 * root.progress : 1
            transformOrigin: Item.Center

        PlasmaExtras.Heading {
            id: dummyHeading
            visible: false
            width: 0
            level: 5
        }

        TextMetrics {
            id: headingMetrics
            font: dummyHeading.font
        }

        Loader {
            id: workspaceStrip
            active: root.showStrip
            visible: root.showStrip
            source: "WorkspaceStrip.qml"
            opacity: searching ? 0 : 1
            enabled: !searching
            Behavior on opacity { NumberAnimation { duration: 150 } }
            anchors.top: parent.top
            anchors.topMargin: root.stripTopY
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width - Kirigami.Units.gridUnit * 4, item ? item.implicitWidth : 0)
            height: root.stripHeight
            onStatusChanged: if (status === Loader.Error) console.warn("TomoDrawer: WorkspaceStrip failed to load")
        }

        TextField {
            id: searchField

            visible: plasmoid.configuration.showSearch
            enabled: visible

            anchors.top: parent.top
            anchors.topMargin: root.searchTopY
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(Kirigami.Units.gridUnit * 20, (root.width * 0.25) + (leftInset * 2))
            leftInset: -(searchIcon.width + Kirigami.Units.smallSpacing * 4)
            rightInset: -(searchIcon.width + Kirigami.Units.smallSpacing * 4)

            color: drawerTheme.textColor
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            
            placeholderText: i18n("Search")
            placeholderTextColor: drawerTheme.softTextColor

            onTextChanged: {
                runnerModel.query = text;
            }

            background: Rectangle {
                id: searchFieldBackground
                anchors.verticalCenter: parent.verticalCenter
                height: parent.height * 0.85
                radius: plasmoid.configuration.uiStyle === 1 ? height / 2 : height * 0.25
                color: colorWithAlpha(drawerTheme.textColor, .15)
            }

            Kirigami.Icon {
                id: searchIcon
                source: "search-icon"
                visible: true
                width:  searchFieldBackground.height
                height: width
                roundToIconSize: true
                anchors {
                    left: searchFieldBackground.left
                    leftMargin: Kirigami.Units.smallSpacing * 2
                    verticalCenter: parent.verticalCenter
                }
                isMask: true
                color: drawerTheme.iconColor
            }

            Keys.onPressed: function (event) {
                if (searching && (event.key == Qt.Key_Enter || event.key == Qt.Key_Return)) {
                    event.accepted = true;
                    if (!content.item.currentMatch) {
                        content.item.selectFirst();
                    }
                    //content.item.triggerSelected();
                    return;
                }

                if (event.key == Qt.Key_Tab || event.key == Qt.Key_Down || (event.key == Qt.Key_Backtab && !systemActionsGrid.visible)) {
                    event.accepted = true;
                    content.focus = true;
                    content.item.selectFirst();
                } else if (event.key == Qt.Key_Backtab) {
                    event.accepted = true;
                    systemActionsGrid.focus = true;
                    systemActionsGrid.trySelect(0, 0);
                }
            }

            Keys.onReleased: function (event) {
                if (searching && (event.key == Qt.Key_Enter || event.key == Qt.Key_Return)) {
                    event.accepted = true;
                    content.item.triggerSelected();
                    return;
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "red"
                opacity: 0.05
                visible: root.debugFocus && searchField.activeFocus
                z: 100
            }
        }

        Component {
            id: runnerResultsViewComponent
            RunnerResultsView {
                id: runnerResultsView

                width: Math.min(Kirigami.Units.gridUnit * 32, root.width * 0.33)
                anchors.horizontalCenter: parent.horizontalCenter

                visible: searching
                enabled: visible
                
                focus: true

                iconSize: plasmoid.configuration.searchIconSize
                shrinkIconsToNative: plasmoid.configuration.adaptiveSearchIconSize

                Rectangle {
                    anchors.fill: parent
                    color: "red"
                    opacity: 0.05
                    visible: root.debugFocus && parent.activeFocus
                    z: 100
                }

                model: runnerModel
            }
        }

        Component {
            id: appsGridViewComponent
            TomoAppGrid {
                id: appsGridView

                visible: !searching && appsModel.count > 0
                enabled: visible
                focus: true

                iconSize: plasmoid.configuration.appIconSize
            }
        }

        // Switch between apps grid or runner results based on whether searching or not
        Loader {
            id: content
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                bottom: parent.bottom
                topMargin: root.contentTopY
                bottomMargin: contentMargin
                // margins: contentMargin
            }
            sourceComponent: !searching ? appsGridViewComponent : runnerResultsViewComponent
            active: root.visible
            visible: !root.overviewMode || root.searching
            enabled: visible
            focus: true

            function keyNavUp() {
                if (searchField.visible) {
                    item.removeSelection();
                    searchField.focus = true;
                } else if (systemActionsGrid.visible) {
                    keyNavDown();
                }
            }
            function keyNavDown() {
                if (systemActionsGrid.visible) {
                    item.removeSelection();
                    systemActionsGrid.focus = true;
                    systemActionsGrid.trySelect(0, 0);
                } else if (searchField.visible) {
                    keyNavUp();
                }
            }

            onLoaded: {
                item.keyNavUp.connect(keyNavUp);
                item.keyNavDown.connect(keyNavDown);
            }

            Keys.onPressed: function (event) {
                if (event.key == Qt.Key_Backtab) {
                    event.accepted = true;
                    keyNavUp();
                } else if (event.key == Qt.Key_Tab) {
                    event.accepted = true;
                    keyNavDown();
                }
            }
        }

        // Windows overview: the windows of the selected desktop, drag one onto a desktop tab to move it
        Loader {
            id: windowsOverview
            active: root.visible
            source: "WindowsOverview.qml"
            visible: opacity > 0
            opacity: (root.overviewMode && !root.searching) ? 1 : 0
            enabled: root.overviewMode && !root.searching
            Behavior on opacity { NumberAnimation { duration: 180 } }
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                bottom: parent.bottom
                topMargin: root.contentTopY
                bottomMargin: root.contentMargin
            }
            width: Math.min(parent.width - Kirigami.Units.gridUnit * 6, Kirigami.Units.gridUnit * 90)
            onStatusChanged: if (status === Loader.Error) console.warn("TomoDrawer: WindowsOverview failed to load")
        }

        // switch between "Windows" and "Apps" with the mouse (the Super key does the same)
        Row {
            id: modeSwitch
            visible: plasmoid.configuration.overviewEnabled && !root.searching
            spacing: Kirigami.Units.smallSpacing
            anchors.verticalCenter: searchField.verticalCenter
            anchors.left: searchField.right
            anchors.leftMargin: searchField.height + Kirigami.Units.gridUnit * 2
            Repeater {
                model: [{ m: 1, label: i18n("Windows"), icon: "window-duplicate" },
                        { m: 0, label: i18n("Apps"), icon: "view-grid" }]
                delegate: Rectangle {
                    id: pill
                    required property var modelData
                    readonly property bool on: root.mode === pill.modelData.m
                    height: Math.round(searchField.height * 0.85)
                    width: pillRow.implicitWidth + Kirigami.Units.gridUnit * 1.4
                    radius: height / 2
                    color: pill.on ? drawerTheme.accentColor
                                   : (pillMa.containsMouse ? Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.18)
                                                           : drawerTheme.cardColor)
                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Kirigami.Units.iconSizes.small; height: width
                            source: pill.modelData.icon
                            isMask: true
                            color: pill.on ? "white" : drawerTheme.textColor
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: pill.modelData.label
                            color: pill.on ? "white" : drawerTheme.textColor
                            font.bold: pill.on
                        }
                    }
                    MouseArea {
                        id: pillMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.mode = pill.modelData.m
                    }
                }
            }
        }

        // paged layouts: big arrows at both screen edges (click, or hold a dragged app over one)
        Repeater {
            model: [-1, 1]
            delegate: Rectangle {
                id: arrow
                required property int modelData
                readonly property var g: content.item
                readonly property bool avail: !!g && g.paged === true && !root.searching && !root.overviewMode && g.pageCount > 1
                                              && (modelData < 0 ? g.pageIndex > 0 : g.pageIndex < g.pageCount - 1)
                readonly property bool armedByDrag: !!g && g.edgeDir === modelData

                visible: opacity > 0
                opacity: avail ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                width: Kirigami.Units.gridUnit * 3
                height: width
                radius: width / 2
                x: modelData < 0 ? Kirigami.Units.gridUnit * 1.5 : root.width - width - Kirigami.Units.gridUnit * 1.5
                y: root.contentTopY + (stage.height - root.contentTopY - root.contentMargin) / 2 - height / 2
                color: armedByDrag ? drawerTheme.accentColor : drawerTheme.cardColor
                border.width: 1
                border.color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.25)
                scale: armedByDrag ? 1.25 : (arrowMa.containsMouse ? 1.1 : 1)
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: parent.width * 0.55
                    height: width
                    source: arrow.modelData < 0 ? "go-previous-symbolic" : "go-next-symbolic"
                    isMask: true
                    color: arrow.armedByDrag ? "white" : drawerTheme.textColor
                }
                MouseArea {
                    id: arrowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: arrow.avail
                    onClicked: {
                        if (arrow.modelData < 0) arrow.g.prevPage(); else arrow.g.nextPage();
                    }
                }
            }
        }

        ItemGridView {
            id: systemActionsGrid
            
            model: systemFavoritesModel

            visible: count > 0 && plasmoid.configuration.showSystemActions
            enabled: visible

            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                margins: Kirigami.Units.largeSpacing
                bottomMargin: (contentMargin / 2) - (height / 2)
            }

            iconSize: plasmoid.configuration.systemActionIconSize
            cellWidth: iconSize + (Kirigami.Units.largeSpacing * (showLabels ? 6 : 2))
            cellHeight: cellWidth
            // height: cellHeight
            // width: cellWidth * count
            numberColumns: model.count
            // maxVisibleRows: 1
            
            opacity: 0.9

            dragEnabled: true
            showLabels: plasmoid.configuration.showSystemActionLabels
            setIconColorBasedOnTheme: true
            forceSymbolicIcons: plasmoid.configuration.useSymbolicSystemActionIcons

            onKeyNavUp: {
                currentIndex = -1;
                content.focus = true;
                content.item.selectLast();
            }

            Keys.onPressed: function (event) {
                if (event.key == Qt.Key_Backtab || (event.key == Qt.Key_Tab && !searchField.visible)) {
                    event.accepted = true;
                    currentIndex = -1;
                    content.focus = true;
                    content.item.selectFirst();
                } else if (event.key == Qt.Key_Tab) {
                    event.accepted = true;
                    currentIndex = -1;
                    searchField.focus = true;
                }
            }
        }
 
        }

        // small floating card that follows the pointer while a window is dragged to another desktop tab
        Item {
            id: dragOverlay
            anchors.fill: parent
            z: 1000
            visible: false
            property var winIcon: ""
            property string winTitle: ""

            function start(icon, title) { winIcon = icon; winTitle = title; visible = true; }
            function moveTo(sx, sy) {
                const p = dragOverlay.mapFromItem(null, sx, sy);
                ghostCard.x = p.x - ghostCard.width / 2;
                ghostCard.y = p.y - ghostCard.height / 2;
            }
            function stop() { visible = false; }

            Rectangle {
                id: ghostCard
                width: Kirigami.Units.gridUnit * 11
                height: Kirigami.Units.gridUnit * 3.4
                radius: plasmoid.configuration.uiStyle === 1 ? height / 2.6 : height / 5
                color: drawerTheme.isDark ? Qt.rgba(0.2, 0.2, 0.24, 0.96) : Qt.rgba(1, 1, 1, 0.96)
                border.width: 2
                border.color: drawerTheme.accentColor
                opacity: 0.95
                rotation: -3
                Row {
                    anchors.centerIn: parent
                    spacing: Kirigami.Units.largeSpacing
                    width: parent.width - Kirigami.Units.gridUnit
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Kirigami.Units.iconSizes.medium; height: width
                        animated: false
                        source: dragOverlay.winIcon
                        fallback: "application-x-executable"
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Kirigami.Units.iconSizes.medium - Kirigami.Units.largeSpacing
                        elide: Text.ElideRight
                        text: dragOverlay.winTitle
                        color: drawerTheme.isDark ? "#f2f2f5" : "#1b1d24"
                    }
                }
            }
        }

        Keys.onPressed: function (event) {
            if (searchField.focus || !searchField.visible) {
                return;
            }

            if (event.key == Qt.Key_Backspace) {
                event.accepted = true;
                searchField.focus = true;
                searchField.text = searchField.text.slice(0, -1);
            } else if (event.text != "") {
                event.accepted = true;
                searchField.focus = true;
                searchField.text = searchField.text + event.text;
            }
        }
    }

    Component.onCompleted: {
        kicker.reset.connect(reset);
    }
}
