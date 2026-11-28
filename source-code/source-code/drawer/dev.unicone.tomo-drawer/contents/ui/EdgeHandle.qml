// SPDX-License-Identifier: MIT
// Tomo Drawer - small edge handle: press and drag inward to slide the drawer in from that side
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmaCore.Dialog {
    id: handle

    property var dashWindow

    readonly property int side: plasmoid.configuration.edgeHandleSide   // 0 = left, 1 = right
    readonly property rect sg: plasmoid.screenGeometry
    readonly property int handleW: Kirigami.Units.gridUnit
    readonly property int handleH: Kirigami.Units.gridUnit * 5

    visible: plasmoid.configuration.edgeHandleEnabled && dashWindow !== null && !dashWindow.visible
    type: PlasmaCore.Dialog.Normal
    backgroundHints: PlasmaCore.Types.NoBackground
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    location: side === 0 ? PlasmaCore.Types.LeftEdge : PlasmaCore.Types.RightEdge

    x: side === 0 ? sg.x : sg.x + sg.width - handleW
    y: sg.y + (sg.height - handleH) * plasmoid.configuration.edgeHandleOffset / 100

    mainItem: Item {
        implicitWidth: handle.handleW
        implicitHeight: handle.handleH

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: drawerTheme.accentColor
            opacity: ma.pressed ? 0.9 : (ma.containsMouse ? 0.7 : 0.45)
            Behavior on opacity { NumberAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 0.8; height: width
                source: handle.side === 0 ? "go-next-symbolic" : "go-previous-symbolic"
                isMask: true; color: "white"
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            property real startX: 0
            property bool fired: false

            onPressed: mouse => { startX = mouse.x; fired = false; }
            onReleased: fired = false
            onPositionChanged: mouse => {
                if (!pressed || fired || !handle.dashWindow) return;
                const d = handle.side === 0 ? mouse.x - startX : startX - mouse.x;
                if (d > Kirigami.Units.gridUnit) {
                    fired = true;
                    handle.dashWindow.openFrom(handle.side === 0 ? "left" : "right");
                }
            }
        }
    }
}
