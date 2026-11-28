// SPDX-License-Identifier: MIT
// Tomo Drawer - GNOME-overview style virtual desktop strip
//   * windows are drawn as light "schematic" boxes (real size/position + app icon);
//     no live video streams (no PipeWire). One small task model per desktop, filtered by Plasma.
//   * click a desktop -> switch to it       * click a window -> jump to that window
//   * "+" tile -> new desktop               * x on hover -> remove desktop
//   * press, hold and drag a window onto another desktop tab -> the window moves there
//     (drop it on the "+" tab -> it goes to a brand new desktop)
//   * in the windows overview (Super key) the strip is bigger and clicking a tab only switches the view
// Desktop actions go through KWin's D-Bus API (works on X11 and Wayland).
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import QtQuick.Controls
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Item {
    id: strip

    readonly property real screenWidth: root.width
    readonly property real screenHeight: root.height
    readonly property real labelH: Kirigami.Units.gridUnit * 1.6
    readonly property real thumbH: Math.max(1, height - labelH)
    readonly property real thumbW: thumbH * (screenWidth / Math.max(1, screenHeight))
    readonly property rect sg: plasmoid.screenGeometry
    // reference screen rectangle (falls back to the drawer size if Plasma gives no geometry)
    readonly property real refX: sg.width > 0 ? sg.x : 0
    readonly property real refY: sg.height > 0 ? sg.y : 0
    readonly property real refW: Math.max(1, sg.width > 0 ? sg.width : screenWidth)
    readonly property real refH: Math.max(1, sg.height > 0 ? sg.height : screenHeight)
    readonly property bool animOn: !plasmoid.configuration.disableAnimations
    readonly property bool kawaii: plasmoid.configuration.uiStyle === 1

    implicitWidth: row.width

    // set by the app grid / windows overview while something is dragged over a desktop card
    // (-1 = none, -2 = the "+" tab)
    property int dropHover: -1
    readonly property bool overview: root.overviewMode
    readonly property int desktopCount: vdi.numberOfDesktops

    // which desktop card is under this scene position? (-1 = none, -2 = the "+" tab)
    function desktopAt(sx, sy) {
        for (let i = 0; i < row.children.length; i++) {
            const c = row.children[i];
            if (c.isDesktopCell === true || c.isAddCell === true) {
                const p = c.mapFromItem(null, sx, sy);
                if (p.x >= 0 && p.x <= c.width && p.y >= 0 && p.y <= strip.thumbH) return c.isAddCell === true ? -2 : c.index;
            }
        }
        return -1;
    }

    // move the window `row` of a TasksModel to desktop number `di` (-2 = a new desktop)
    function moveWindow(model, winRow, di) {
        const mi = model.makeModelIndex(winRow);
        if (di === -2) {
            model.requestNewVirtualDesktop(mi);
        } else if (di >= 0 && di < vdi.desktopIds.length) {
            model.requestVirtualDesktops(mi, [vdi.desktopIds[di]]);
        }
    }

    TaskManager.VirtualDesktopInfo { id: vdi }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => disconnectSource(sourceName)
        function run(cmd) {
            console.log("TomoDrawer:", cmd);
            connectSource(cmd + " #" + Date.now());
        }
    }

    readonly property string kwin: "dbus-send --session --type=method_call --dest=org.kde.KWin "
    function switchTo(index) {
        root.noteInternalSwitch();      // this switch comes from the drawer: do not auto-close because of it
        const n = index + 1;
        shell.run("busctl --user call org.kde.KWin /KWin org.kde.KWin setCurrentDesktop i " + n
                  + " || " + kwin + "/KWin org.kde.KWin.setCurrentDesktop int32:" + n);
    }
    function addDesktop() {
        const n = vdi.numberOfDesktops;
        shell.run(kwin + "/VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop uint32:" + n
                  + " string:'" + i18n("Desktop %1", n + 1) + "'");
    }
    function removeDesktop(id) {
        shell.run(kwin + "/VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.removeDesktop string:'" + id + "'");
    }

    Flickable {
        anchors.fill: parent
        clip: true
        contentWidth: Math.max(row.width, width)
        contentHeight: height
        boundsBehavior: Flickable.StopAtBounds

        Row {
            id: row
            x: Math.max(0, (strip.width - width) / 2)
            spacing: Kirigami.Units.gridUnit

            Repeater {
                model: vdi.desktopIds

                delegate: Item {
                    id: cell
                    required property int index
                    required property var modelData
                    readonly property bool current: String(modelData) === String(vdi.currentDesktop)
                    readonly property bool isDesktopCell: true
                    readonly property bool dropOver: strip.dropHover === index

                    width: strip.thumbW
                    height: strip.height

                    Rectangle {
                        id: thumb
                        width: parent.width
                        height: strip.thumbH
                        radius: strip.kawaii ? Math.max(12, height * 0.14) : Math.max(8, height * 0.08)
                        clip: true
                        color: drawerTheme.cardColor
                        border.width: (cell.current || cell.dropOver) ? 3 : 1
                        border.color: (cell.current || cell.dropOver) ? drawerTheme.accentColor
                                                   : Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.2)
                        scale: cell.dropOver ? 1.1 : (bg.containsMouse ? 1.04 : 1)
                        Behavior on scale {
                            enabled: strip.animOn
                            NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 }
                        }

                        // click on the desktop itself
                        MouseArea {
                            id: bg
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                strip.switchTo(cell.index);
                                // overview: just show the windows of that desktop; apps view: go there and close
                                if (!strip.overview) Qt.callLater(function () { root.animatedToggle(); });
                            }
                        }

                        // windows living on this desktop: a small model per desktop, filtered by
                        // Plasma's task manager itself (same approach as Tomo DrawerShell)
                        TaskManager.TasksModel {
                            id: tasks
                            virtualDesktop: cell.modelData
                            filterByVirtualDesktop: true
                            groupMode: TaskManager.TasksModel.GroupDisabled
                        }
                        Repeater {
                            model: tasks
                            delegate: Item {
                                id: w
                                readonly property var g: model.Geometry
                                readonly property bool hasGeo: g !== undefined && g !== null && g.width > 0 && g.height > 0
                                visible: model.IsWindow !== false && hasGeo
                                width: hasGeo ? Math.max(18, g.width / strip.refW * thumb.width) : 0
                                height: hasGeo ? Math.max(14, g.height / strip.refH * thumb.height) : 0
                                x: hasGeo ? Math.max(0, Math.min(thumb.width - width, (g.x - strip.refX) / strip.refW * thumb.width)) : 0
                                y: hasGeo ? Math.max(0, Math.min(thumb.height - height, (g.y - strip.refY) / strip.refH * thumb.height)) : 0
                                opacity: wma.dragging ? 0.25 : (model.IsMinimized === true ? 0.4 : 1)

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 4
                                    clip: true
                                    color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.16)
                                    border.width: 1
                                    border.color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.45)

                                    // app icon centred in the window box
                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: Math.max(10, Math.min(parent.width, parent.height) * 0.6)
                                        height: width
                                        animated: false
                                        source: model.decoration
                                        fallback: "application-x-executable"
                                    }
                                    MouseArea {
                                        id: wma
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        preventStealing: true
                                        property bool dragging: false
                                        property bool wasDragged: false
                                        property real px: 0
                                        property real py: 0

                                        onPressed: mouse => { px = mouse.x; py = mouse.y; wasDragged = false; }
                                        onPositionChanged: mouse => {
                                            if (!pressed) return;
                                            if (!dragging && Math.hypot(mouse.x - px, mouse.y - py) > 6) {
                                                dragging = true;
                                                wasDragged = true;
                                                dragOverlay.start(model.decoration, model.display ?? "");
                                            }
                                            if (dragging) {
                                                const q = wma.mapToItem(null, mouse.x, mouse.y);
                                                dragOverlay.moveTo(q.x, q.y);
                                                strip.dropHover = strip.desktopAt(q.x, q.y);
                                            }
                                        }
                                        onReleased: mouse => {
                                            if (!dragging) return;
                                            const q = wma.mapToItem(null, mouse.x, mouse.y);
                                            const di = strip.desktopAt(q.x, q.y);
                                            dragOverlay.stop();
                                            strip.dropHover = -1;
                                            dragging = false;
                                            if (di !== -1 && di !== cell.index) strip.moveWindow(tasks, index, di);
                                        }
                                        onCanceled: { dragOverlay.stop(); strip.dropHover = -1; dragging = false; }
                                        onClicked: {
                                            if (wasDragged) { wasDragged = false; return; }
                                            tasks.requestActivate(tasks.makeModelIndex(index));
                                            Qt.callLater(function () { root.animatedToggle(); });
                                        }
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 4
                                        color: "transparent"
                                        border.width: wma.containsMouse ? 2 : 0
                                        border.color: drawerTheme.accentColor
                                    }
                                }
                            }
                        }

                        // remove desktop (only when more than one exists)
                        Rectangle {
                            visible: bg.containsMouse && vdi.numberOfDesktops > 1
                            z: 10
                            width: Kirigami.Units.gridUnit * 1.5; height: width; radius: width / 2
                            anchors { top: parent.top; right: parent.right; margins: 6 }
                            color: closeMa.containsMouse ? "#e5484d" : drawerTheme.accentColor
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: parent.width * 0.6; height: width
                                source: "window-close-symbolic"
                                isMask: true; color: "white"
                            }
                            MouseArea {
                                id: closeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: strip.removeDesktop(cell.modelData)
                            }
                        }
                    }

                    Label {
                        anchors { top: thumb.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: vdi.desktopNames[cell.index] ?? ""
                        color: drawerTheme.textColor
                        font.bold: cell.current
                        opacity: cell.current ? 1 : 0.7
                    }
                }
            }

            // "+" : add a new virtual desktop (also a drop target: the dropped window gets its own new desktop)
            Item {
                id: addCell
                readonly property bool isAddCell: true
                readonly property bool dropOver: strip.dropHover === -2
                width: strip.thumbW
                height: strip.height
                Rectangle {
                    width: parent.width
                    height: strip.thumbH
                    radius: strip.kawaii ? Math.max(12, height * 0.14) : Math.max(8, height * 0.08)
                    color: (addMa.containsMouse || addCell.dropOver) ? drawerTheme.cardColor : "transparent"
                    border.width: addCell.dropOver ? 3 : 1
                    border.color: addCell.dropOver ? drawerTheme.accentColor
                                  : Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.3)
                    scale: (addMa.containsMouse || addCell.dropOver) ? 1.04 : 1
                    Behavior on scale {
                        enabled: strip.animOn
                        NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 }
                    }
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Kirigami.Units.iconSizes.large; height: width
                        source: "list-add-symbolic"
                        isMask: true; color: drawerTheme.textColor
                    }
                    MouseArea {
                        id: addMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: strip.addDesktop()
                    }
                }
            }
        }
    }
}
