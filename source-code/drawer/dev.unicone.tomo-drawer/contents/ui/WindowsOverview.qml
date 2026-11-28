// SPDX-License-Identifier: MIT
// Tomo Drawer - windows overview (first press of the Super key / launcher button)
//   * the big desktop tabs are at the top (WorkspaceStrip), the windows of the selected desktop are shown here
//   * click a window -> jump to it            * middle click / x -> close the window
//   * press, hold and drag a window onto another desktop tab (or the "+" tab = new desktop) -> it moves there
// Windows are drawn as cards with the app icon and title (no live video streams / PipeWire).
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import QtQuick.Controls
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Item {
    id: ov

    readonly property bool kawaii: plasmoid.configuration.uiStyle === 1
    readonly property bool animOn: !plasmoid.configuration.disableAnimations
    readonly property real gap: Kirigami.Units.gridUnit
    readonly property real titleH: Kirigami.Units.gridUnit * 2

    TaskManager.VirtualDesktopInfo { id: vdi }

    // windows of the desktop that is currently selected in the strip
    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: vdi.currentDesktop
        filterByVirtualDesktop: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    function currentIndex() {
        for (let i = 0; i < vdi.desktopIds.length; i++) {
            if (String(vdi.desktopIds[i]) === String(vdi.currentDesktop)) return i;
        }
        return -1;
    }

    readonly property int count: rep.count
    readonly property int cols: count <= 1 ? 1 : (count <= 4 ? 2 : (count <= 9 ? 3 : 4))
    readonly property real cardW: Math.max(Kirigami.Units.gridUnit * 8,
                                           Math.min(Kirigami.Units.gridUnit * 24, (fl.width - (cols + 1) * gap) / cols))
    readonly property real cardH: cardW * 0.62

    Label {
        id: heading
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        height: ov.titleH
        verticalAlignment: Text.AlignVCenter
        text: {
            const i = ov.currentIndex();
            const name = i >= 0 ? (vdi.desktopNames[i] ?? "") : "";
            return ov.count > 0 ? i18np("%2: %1 window", "%2: %1 windows", ov.count, name) : name;
        }
        color: drawerTheme.softTextColor
        font.bold: true
    }

    Label {
        visible: ov.count === 0
        anchors.centerIn: parent
        text: i18n("No windows on this desktop")
        color: drawerTheme.softTextColor
        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
    }

    Flickable {
        id: fl
        anchors { fill: parent; topMargin: ov.titleH }
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, flow.height + ov.gap)
        boundsBehavior: Flickable.StopAtBounds

        // scrollbar only when there are more windows than fit
        ScrollBar.vertical: ScrollBar {
            id: sbar
            policy: fl.contentHeight > fl.height + 1 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            interactive: true
            contentItem: Rectangle {
                implicitWidth: Kirigami.Units.smallSpacing * 1.5
                radius: width / 2
                color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, sbar.pressed ? 0.75 : 0.4)
            }
            background: Rectangle {
                implicitWidth: Kirigami.Units.smallSpacing * 1.5
                radius: width / 2
                color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.08)
            }
        }

        Flow {
            id: flow
            spacing: ov.gap
            width: ov.cols * (ov.cardW + ov.gap) - ov.gap
            x: Math.max(0, (fl.width - width) / 2)
            y: Math.max(ov.gap / 2, (fl.height - height) / 2)

            Repeater {
                id: rep
                model: tasks
                delegate: Item {
                    id: card
                    width: ov.cardW
                    height: ov.cardH

                    readonly property bool active: model.IsActive === true
                    readonly property bool minimized: model.IsMinimized === true
                    property bool dragging: false
                    property bool wasDragged: false
                    property real px: 0
                    property real py: 0

                    Rectangle {
                        id: face
                        anchors.fill: parent
                        radius: ov.kawaii ? Math.max(14, height * 0.12) : Math.max(8, height * 0.07)
                        color: card.dragging ? Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.05)
                                             : drawerTheme.cardColor
                        border.width: (cma.containsMouse || card.active) ? 3 : 1
                        border.color: (cma.containsMouse || card.active) ? drawerTheme.accentColor
                                      : Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.2)
                        opacity: card.dragging ? 0.35 : (card.minimized ? 0.6 : 1)
                        scale: card.dragging ? 0.96 : (cma.containsMouse ? 1.03 : 1)
                        Behavior on scale { enabled: ov.animOn; NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on opacity { enabled: ov.animOn; NumberAnimation { duration: 120 } }

                        // header: small icon + title
                        Row {
                            id: head
                            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Kirigami.Units.largeSpacing }
                            spacing: Kirigami.Units.smallSpacing
                            Kirigami.Icon {
                                width: Kirigami.Units.iconSizes.smallMedium; height: width
                                animated: false
                                source: model.decoration
                                fallback: "application-x-executable"
                            }
                            Label {
                                width: head.width - Kirigami.Units.iconSizes.smallMedium - closeBtn.width - Kirigami.Units.smallSpacing * 2
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: model.display ?? ""
                                color: drawerTheme.textColor
                                font.bold: card.active
                            }
                            Item { id: closeBtn; width: Kirigami.Units.gridUnit * 1.5; height: width }
                        }

                        // big icon in the middle
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: head.height / 2
                            width: Math.min(parent.width, parent.height) * 0.42; height: width
                            animated: false
                            source: model.decoration
                            fallback: "application-x-executable"
                        }

                        // close button (shown on hover)
                        Rectangle {
                            visible: cma.containsMouse && !card.dragging
                            z: 10
                            width: Kirigami.Units.gridUnit * 1.5; height: width; radius: width / 2
                            anchors { top: parent.top; right: parent.right; margins: Kirigami.Units.largeSpacing }
                            color: xMa.containsMouse ? "#e5484d" : drawerTheme.accentColor
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: parent.width * 0.6; height: width
                                source: "window-close-symbolic"
                                isMask: true; color: "white"
                            }
                            MouseArea {
                                id: xMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: tasks.requestClose(tasks.makeModelIndex(index))
                            }
                        }
                    }

                    MouseArea {
                        id: cma
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                        onPressed: mouse => {
                            card.px = mouse.x; card.py = mouse.y;
                            card.wasDragged = false;
                        }
                        onPositionChanged: mouse => {
                            if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
                            if (!card.dragging && Math.hypot(mouse.x - card.px, mouse.y - card.py) > 8) {
                                card.dragging = true;
                                card.wasDragged = true;
                                dragOverlay.start(model.decoration, model.display ?? "");
                            }
                            if (card.dragging) {
                                const q = cma.mapToItem(null, mouse.x, mouse.y);
                                dragOverlay.moveTo(q.x, q.y);
                                const s = workspaceStrip.item;
                                if (s) s.dropHover = s.desktopAt(q.x, q.y);
                            }
                        }
                        onReleased: mouse => {
                            if (!card.dragging) return;
                            const q = cma.mapToItem(null, mouse.x, mouse.y);
                            const s = workspaceStrip.item;
                            const di = s ? s.desktopAt(q.x, q.y) : -1;
                            dragOverlay.stop();
                            if (s) s.dropHover = -1;
                            card.dragging = false;
                            if (s && di !== -1 && di !== ov.currentIndex()) s.moveWindow(tasks, index, di);
                        }
                        onCanceled: {
                            dragOverlay.stop();
                            const s = workspaceStrip.item;
                            if (s) s.dropHover = -1;
                            card.dragging = false;
                        }
                        onClicked: mouse => {
                            if (card.wasDragged) { card.wasDragged = false; return; }
                            if (mouse.button === Qt.MiddleButton) {
                                tasks.requestClose(tasks.makeModelIndex(index));
                                return;
                            }
                            tasks.requestActivate(tasks.makeModelIndex(index));
                            Qt.callLater(function () { root.animatedToggle(); });
                        }
                    }
                }
            }
        }
    }
}
