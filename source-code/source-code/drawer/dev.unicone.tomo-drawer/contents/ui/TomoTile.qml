// SPDX-License-Identifier: MIT
// Tomo Drawer - one tile (app / user group / category), shared by the GNOME grid and the Android pages
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import QtQuick.Controls
import org.kde.plasma.components 3.0 as PC3
import org.kde.kirigami as Kirigami

Item {
    id: cell

    required property var ctl          // the TomoAppGrid controller
    property int gidx: 0               // index into ctl.shown

    property var override: null        // dock tiles bring their own tile
    property bool forceHover: false
    readonly property var tile: override !== null ? override
                                : (gidx >= 0 && gidx < ctl.shown.length ? ctl.shown[gidx] : null)
    readonly property string kind: tile ? tile.kind : ""
    readonly property bool isGroup: kind === "group"
    readonly property bool isCategory: kind === "category"
    readonly property bool selected: GridView.isCurrentItem && ctl.viewFocused
    readonly property bool hovered: forceHover || ctl.hoverIdx === gidx
    readonly property bool isDropTarget: ctl.dragging && ctl.dropIdx === gidx
    readonly property bool isDragSource: ctl.dragging && ctl.pressIdx === gidx

    visible: tile !== null
    width: ctl.cellW
    height: ctl.cellH
    opacity: 0
    scale: 0.6

    Component.onCompleted: popAnim.start()
    SequentialAnimation {
        id: popAnim
        PauseAnimation { duration: cell.ctl.animOn ? Math.min(cell.gidx, 28) * 16 : 0 }
        ParallelAnimation {
            NumberAnimation { target: cell; property: "opacity"; to: 1; duration: cell.ctl.animOn ? 200 : 0 }
            NumberAnimation {
                target: cell; property: "scale"; to: 1
                duration: cell.ctl.animOn ? 420 : 0
                easing.type: Easing.OutBack; easing.overshoot: 1.7
            }
        }
    }

    Rectangle {
        id: card
        width: cell.ctl.tileSize
        height: width
        y: Kirigami.Units.smallSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        radius: cell.ctl.kawaii ? width * 0.30 : width * 0.18
        color: cell.isDropTarget ? Qt.rgba(drawerTheme.accentColor.r, drawerTheme.accentColor.g, drawerTheme.accentColor.b, 0.35)
                                 : drawerTheme.cardColor
        border.width: (cell.selected || cell.isDropTarget) ? 2 : (cell.ctl.kawaii ? 1 : 0)
        border.color: (cell.selected || cell.isDropTarget) ? drawerTheme.accentColor
                      : Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.14)
        opacity: cell.isDragSource ? 0.3 : 1
        scale: (cell.ctl.pressIdx === cell.gidx && cell.ctl.pressedNow && !cell.ctl.dragging) ? 0.92
             : cell.isDropTarget ? 1.15
             : cell.hovered ? 1.08 : 1
        Behavior on scale {
            enabled: cell.ctl.animOn
            NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }

        SequentialAnimation on rotation {
            id: wiggle
            running: cell.hovered && cell.ctl.kawaii && cell.ctl.animOn && !cell.ctl.dragging
            loops: Animation.Infinite
            NumberAnimation { to: -4; duration: 110 }
            NumberAnimation { to: 4; duration: 220 }
            NumberAnimation { to: 0; duration: 110 }
            onRunningChanged: if (!running) card.rotation = 0
        }

        // single app, or a category (its own icon)
        Kirigami.Icon {
            visible: !cell.isGroup
            anchors.centerIn: parent
            width: parent.width * 0.62
            height: width
            animated: false
            source: cell.isCategory ? cell.tile.icon
                    : ((cell.tile && cell.tile.app) ? cell.tile.app.icon : "")
        }

        // user group: 2x2 preview
        Grid {
            visible: cell.isGroup
            anchors.centerIn: parent
            columns: 2
            spacing: parent.width * 0.06
            Repeater {
                model: cell.isGroup ? cell.tile.members.slice(0, 4) : []
                delegate: Kirigami.Icon {
                    required property var modelData
                    width: card.width * 0.34
                    height: width
                    animated: false
                    source: modelData.icon
                }
            }
        }
    }

    PC3.Label {
        anchors {
            top: card.bottom
            topMargin: Kirigami.Units.largeSpacing
            left: parent.left
            right: parent.right
            leftMargin: Kirigami.Units.smallSpacing
            rightMargin: Kirigami.Units.smallSpacing
        }
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        maximumLineCount: 1
        text: !cell.tile ? ""
              : (cell.isGroup || cell.isCategory) ? cell.tile.name
              : cell.tile.app.label
        color: drawerTheme.textColor
        font.bold: cell.isGroup || cell.isCategory
    }
}
