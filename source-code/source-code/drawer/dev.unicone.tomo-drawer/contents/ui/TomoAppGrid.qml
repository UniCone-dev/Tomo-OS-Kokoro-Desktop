// SPDX-License-Identifier: MIT
// Tomo Drawer - app grid, five layouts:
//   0  GNOME            one scrolling grid (categories = folders, scrollbar only when needed)
//   1  Android pages    swipe pages: Favorites first, then ONE PAGE PER CATEGORY (or all apps)
//   2  Android + dock   same pages, favorites live in a dock at the bottom of every page
//   3  Android A-Z      one vertical list of all apps with a fast-scroll letter rail
//   4  Android folders  swipe pages: Favorites first, then category folder tiles (tap = open)
// "Categories" off: every app in one list; drag an app onto another to make a group.
// Drag any app onto a desktop of the strip at the top: the app opens on that desktop.
// While dragging on the paged layouts, hold the app at a screen edge (or over an arrow) to flip pages.
// Copyright (C) 2026 UniCone-dev <https://github.com/UniCone-dev>
import QtQuick
import QtQuick.Controls
import QtQml

import org.kde.plasma.plasmoid
import org.kde.plasma.components 3.0 as PC3
import org.kde.kirigami as Kirigami

import "../code/tools.js" as Tools

FocusScope {
    id: grid

    signal keyNavUp
    signal keyNavDown
    signal keyNavLeft
    signal keyNavRight

    property int iconSize: 88

    readonly property bool kawaii: plasmoid.configuration.uiStyle === 1
    readonly property bool animOn: !plasmoid.configuration.disableAnimations
    readonly property int layoutId: plasmoid.configuration.layoutStyle
    readonly property bool paged: layoutId === 1 || layoutId === 2 || layoutId === 4
    readonly property bool hasDock: layoutId === 2
    readonly property bool favPage: layoutId === 1 || layoutId === 4
    readonly property bool usesFavs: layoutId === 1 || layoutId === 2 || layoutId === 4
    readonly property bool azMode: layoutId === 3
    readonly property bool categoriesMode: plasmoid.configuration.showCategories
    readonly property bool groupsOn: !categoriesMode && !azMode
    readonly property int tileSize: Math.round(iconSize * 0.92)
    readonly property int cellW: tileSize + Kirigami.Units.gridUnit * 3
    readonly property int cellH: tileSize + Kirigami.Units.gridUnit * 3.2
    readonly property int columns: Math.max(1, Math.min(plasmoid.configuration.maxNumberColumns,
                                      Math.floor((root.width - Kirigami.Units.gridUnit * 4) / cellW)))
    readonly property real railW: azMode ? Kirigami.Units.gridUnit * 1.8 : 0
    readonly property real sbW: Kirigami.Units.gridUnit * 0.8

    implicitWidth: columns * cellW + Kirigami.Units.gridUnit * 1.2 + railW

    // ------------------------------------------------------------------ data
    property var apps: []        // every app once (flat, A-Z)
    property var categories: []  // [{kind:"category", id, name, icon, members:[app]}]
    property var topApps: []     // apps that sit outside any category
    property var groups: []      // user groups [{id, name, apps:[favoriteId]}] (saved in config)
    property var tiles: []       // folder / group / app tiles (GNOME grid, folder pages)
    property var favs: []        // favorite favoriteIds
    property var favTiles: []
    property string openGroupId: ""

    // what is on screen, in order, and how it is split into pages (paged layouts)
    property var shown: []
    property var pages: []       // [{title, start, len, fav}]
    property var letters: []     // A-Z layout: [{ch, idx}]

    readonly property var openGroup: {
        if (openGroupId === "") return null;
        for (let i = 0; i < tiles.length; i++) {
            const k = tiles[i].kind;
            if ((k === "group" || k === "category") && tiles[i].id === openGroupId) return tiles[i];
        }
        return null;
    }

    // interaction state shared with the tiles
    property int hoverIdx: -1
    property int pressIdx: -1
    property int dropIdx: -1
    property bool pressedNow: false
    property bool dragging: false          // an app tile of the main grid is being dragged
    property var dragApp: null             // the app being dragged (main grid or folder sheet)
    property real dragX: 0
    property real dragY: 0
    property int hoverDesktop: -1
    property int edgeDir: 0                // -1 / 1: dragged app is held at the left / right screen edge
    property var pendingApp: null
    readonly property bool viewFocused: view.activeFocus

    // pages
    property int pageIndex: 0
    readonly property int pageCap: pager.pcap
    readonly property int pageCount: Math.max(1, pages.length)
    function pageStart(p) { return pages[p] ? pages[p].start : 0; }
    function pageLen(p) { return pages[p] ? pages[p].len : 0; }
    function nextPage() { pageIndex = Math.min(pageCount - 1, pageIndex + 1); }
    function prevPage() { pageIndex = Math.max(0, pageIndex - 1); }
    function isFavIdx(i) { return favPage && i >= 0 && i < favTiles.length; }

    onPageCountChanged: if (pageIndex >= pageCount) pageIndex = pageCount - 1
    // A layout / categories change (settings dialog or the drawer's right-click menu) must be applied AFTER
    // all the derived properties (paged, azMode, groupsOn ...) have been re-evaluated. Rebuilding right inside
    // the changed-handler sometimes used stale values, which is why menu changes only worked "sometimes".
    property bool pendingPageReset: false
    onLayoutIdChanged: { pendingPageReset = true; relayoutTimer.restart(); }
    onCategoriesModeChanged: relayoutTimer.restart()
    onPageCapChanged: layoutTimer.restart()

    Timer { id: layoutTimer; interval: 30; onTriggered: grid.rebuildLayout() }
    Timer {
        id: relayoutTimer
        interval: 30
        onTriggered: {
            if (grid.pendingPageReset) { grid.pageIndex = 0; grid.pendingPageReset = false; }
            grid.openGroupId = "";
            grid.hoverIdx = -1;
            grid.tiles = grid.buildTiles();
            grid.rebuildLayout();
            if (!grid.paged) view.currentIndex = -1;
        }
    }

    // Turns apps / categories / favorites into `shown` + `pages` for the active layout.
    function appTile(a) { return { kind: "app", app: a }; }
    function rebuildLayout() {
        const out = [];
        const pgs = [];
        const cap = Math.max(1, pageCap);
        function addChunked(title, list) {
            if (list.length === 0) return;
            const n = Math.ceil(list.length / cap);
            for (let i = 0; i < n; i++) {
                const part = list.slice(i * cap, (i + 1) * cap);
                pgs.push({ title: n > 1 ? title + "  " + (i + 1) + "/" + n : title, start: out.length, len: part.length, fav: false });
                part.forEach(t => out.push(t));
            }
        }
        let L = [];
        if (azMode) {
            apps.forEach(a => out.push(appTile(a)));
            const seen = {};
            out.forEach((t, i) => {
                let ch = (t.app.label || "#").charAt(0).toLocaleUpperCase();
                if (ch.toLocaleLowerCase() === ch.toLocaleUpperCase()) ch = "#";
                if (!seen[ch]) { seen[ch] = true; L.push({ ch: ch, idx: i }); }
            });
        } else if (!paged) {
            tiles.forEach(t => out.push(t));
        } else {
            if (favPage) {
                pgs.push({ title: i18n("Favorites"), start: 0, len: favTiles.length, fav: true });
                favTiles.forEach(t => out.push(t));
            }
            if (layoutId === 4) {
                addChunked(categoriesMode ? i18n("Categories") : i18n("All apps"), tiles);
            } else if (categoriesMode) {
                categories.forEach(c => addChunked(c.name, c.members.map(appTile)));
                addChunked(i18n("Other"), topApps.map(appTile));
            } else {
                addChunked(i18n("All apps"), tiles);
            }
        }
        shown = out;
        pages = pgs;
        letters = L;
        if (pageIndex >= pgs.length) pageIndex = Math.max(0, pgs.length - 1);
    }

    // used by MenuRepresentation (Esc / click outside / Tab)
    readonly property bool isAtRoot: openGroupId === ""
    function tryExitDirectory() { openGroupId = ""; }
    function selectFirst() {
        if (paged) { grid.forceActiveFocus(); return; }
        if (shown.length > 0) { view.currentIndex = 0; view.forceActiveFocus(); }
    }
    function selectLast() {
        if (paged) { grid.forceActiveFocus(); return; }
        if (shown.length > 0) { view.currentIndex = shown.length - 1; view.forceActiveFocus(); }
    }
    function removeSelection() { view.currentIndex = -1; }

    Keys.onLeftPressed: event => { if (paged) { prevPage(); event.accepted = true; } else { event.accepted = false; } }
    Keys.onRightPressed: event => { if (paged) { nextPage(); event.accepted = true; } else { event.accepted = false; } }

    // Top level rows of the apps model are either apps or categories (rows with children).
    // Category rows get a second Instantiator over their child model, so their apps are listed too.
    Instantiator {
        id: inst
        model: appsModel
        delegate: QtObject {
            id: top
            readonly property int row: model.index
            readonly property bool isCat: (model.hasChildren ?? false) === true
            readonly property string fid: model.favoriteId ?? ""
            readonly property string label: model.display ?? ""
            readonly property var icon: model.decoration
            readonly property var actions: model.actionList
            readonly property bool hasActions: model.hasActionList ?? false
            readonly property var owner: appsModel
            readonly property var kidModel: isCat ? appsModel.modelForRow(row) : null
            readonly property Instantiator kids: Instantiator {
                model: top.kidModel
                delegate: QtObject {
                    readonly property int row: model.index
                    readonly property string fid: model.favoriteId ?? ""
                    readonly property string label: model.display ?? ""
                    readonly property var icon: model.decoration
                    readonly property var actions: model.actionList
                    readonly property bool hasActions: model.hasActionList ?? false
                    readonly property var owner: top.kidModel
                }
                onObjectAdded: rebuildTimer.restart()
                onObjectRemoved: rebuildTimer.restart()
            }
        }
        onObjectAdded: rebuildTimer.restart()
        onObjectRemoved: rebuildTimer.restart()
    }

    Timer {
        id: rebuildTimer
        interval: 60
        onTriggered: grid.rebuild()
    }

    function rebuild() {
        const all = [];
        const cats = [];
        const tops = [];
        const seen = {};
        for (let i = 0; i < inst.count; i++) {
            const o = inst.objectAt(i);
            if (!o) continue;
            if (o.isCat) {
                const members = [];
                const k = o.kids;
                for (let j = 0; j < k.count; j++) {
                    const c = k.objectAt(j);
                    if (!c) continue;
                    members.push(c);
                    if (c.fid === "" || !seen[c.fid]) { all.push(c); if (c.fid !== "") seen[c.fid] = true; }
                }
                cats.push({ kind: "category", id: "cat" + o.row, name: o.label, icon: o.icon, members: members });
            } else {
                tops.push(o);
                if (o.fid === "" || !seen[o.fid]) { all.push(o); if (o.fid !== "") seen[o.fid] = true; }
            }
        }
        all.sort((a, b) => a.label.localeCompare(b.label));
        apps = all;
        categories = cats;
        topApps = tops;
        maybeSeedFavs();
        tiles = buildTiles();
        favTiles = buildFavTiles();
        rebuildLayout();
    }

    function loadGroups() {
        try {
            const parsed = JSON.parse(plasmoid.configuration.appGroups || "[]");
            groups = Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            groups = [];
        }
        groups.forEach(g => { if (!Array.isArray(g.apps)) g.apps = []; });
    }

    function saveGroups() {
        groups = groups.filter(g => g.apps.length > 0 || g.id === openGroupId);
        plasmoid.configuration.appGroups = JSON.stringify(groups);
        tiles = buildTiles();
        rebuildLayout();
    }

    function buildTiles() {
        const out = [];
        if (categoriesMode) {
            categories.forEach(c => out.push(c));
            topApps.forEach(a => out.push({ kind: "app", app: a }));
            return out;
        }
        const byFid = {};
        apps.forEach(a => { byFid[a.fid] = a; });
        const used = {};
        groups.forEach(g => {
            const members = g.apps.filter(f => byFid[f] !== undefined);
            members.forEach(f => { used[f] = true; });
            out.push({ kind: "group", id: g.id, name: g.name, members: members.map(f => byFid[f]) });
        });
        apps.forEach(a => { if (!used[a.fid]) out.push({ kind: "app", app: a }); });
        return out;
    }

    // ------------------------------------------------------------ favorites
    function loadFavs() {
        try {
            const p = JSON.parse(plasmoid.configuration.favoriteApps || "[]");
            favs = Array.isArray(p) ? p : [];
        } catch (e) {
            favs = [];
        }
    }
    function buildFavTiles() {
        const by = {};
        apps.forEach(a => { by[a.fid] = a; });
        const out = [];
        favs.forEach(f => { if (by[f] !== undefined) out.push({ kind: "app", app: by[f] }); });
        return out;
    }
    function saveFavs() {
        plasmoid.configuration.favoriteApps = JSON.stringify(favs);
        favTiles = buildFavTiles();
        rebuildLayout();
    }
    function isFav(fid) { return favs.indexOf(fid) >= 0; }
    function addFav(fid) { if (!isFav(fid)) { favs = favs.concat([fid]); saveFavs(); } }
    function removeFav(fid) { favs = favs.filter(f => f !== fid); saveFavs(); }
    // first run: fill the favorites page with a few common apps so it is not empty
    function maybeSeedFavs() {
        if (plasmoid.configuration.favoritesSeeded || apps.length === 0) return;
        const re = /firefox|chrom|brave|dolphin|konsole|kate|system settings|discover|terminal|files|browser/i;
        const picked = [];
        for (let i = 0; i < apps.length && picked.length < 8; i++) {
            if (apps[i].fid !== "" && re.test(apps[i].label)) picked.push(apps[i].fid);
        }
        favs = picked;
        plasmoid.configuration.favoritesSeeded = true;
        plasmoid.configuration.favoriteApps = JSON.stringify(favs);
    }

    Component.onCompleted: { loadGroups(); loadFavs(); rebuild(); }

    // ------------------------------------------------------------ group ops
    function newId() { return "g" + Date.now().toString(36) + Math.floor(Math.random() * 1000); }
    function detach(fid) { groups.forEach(g => { g.apps = g.apps.filter(f => f !== fid); }); }
    function inGroup(fid) { return groups.some(g => g.apps.indexOf(fid) >= 0); }

    function createGroup(fids) {
        fids.forEach(f => detach(f));
        groups = groups.filter(g => g.apps.length > 0);
        const g = { id: newId(), name: i18n("Group"), apps: fids.slice() };
        groups.push(g);
        openGroupId = g.id;
        saveGroups();
        renameTimer.restart();
    }
    function addToGroup(fid, gid) {
        detach(fid);
        const g = groups.find(x => x.id === gid);
        if (g) g.apps.push(fid);
        groups = groups.filter(x => x.apps.length > 0 || x.id === gid);
        saveGroups();
    }
    function removeFromGroup(fid) {
        detach(fid);
        saveGroups();
    }
    function renameGroup(gid, name) {
        const g = groups.find(x => x.id === gid);
        if (g && name.trim() !== "") { g.name = name.trim(); saveGroups(); }
    }
    function deleteGroup(gid) {
        groups = groups.filter(g => g.id !== gid);
        if (openGroupId === gid) openGroupId = "";
        saveGroups();
    }
    function showGroup(gid, rename) {
        openGroupId = gid;
        if (rename) renameTimer.restart();
    }

    Timer {
        id: renameTimer
        interval: 280
        onTriggered: {
            if (grid.openGroup && grid.openGroup.kind === "group") { nameField.forceActiveFocus(); nameField.selectAll(); }
        }
    }

    // --------------------------------------------------------------- actions
    function launch(app) {
        app.owner.trigger(app.row, "", null);
        root.animatedToggle();
    }

    function activate(idx) {
        if (idx < 0 || idx >= shown.length) return;
        const t = shown[idx];
        if (t.kind === "group" || t.kind === "category") showGroup(t.id, false); else launch(t.app);
    }

    function dropOn(srcIdx, dstIdx) {
        if (!groupsOn) return;
        if (srcIdx < 0 || dstIdx < 0 || srcIdx === dstIdx) return;
        if (isFavIdx(srcIdx) || isFavIdx(dstIdx)) return;
        const s = shown[srcIdx], d = shown[dstIdx];
        if (!s || !d || s.kind !== "app") return;
        if (d.kind === "app") createGroup([s.app.fid, d.app.fid]);
        else if (d.kind === "group") addToGroup(s.app.fid, d.id);
    }

    // ---- drag an app onto a desktop of the strip: switch there, then open the app
    function desktopAtScene(sx, sy) {
        if (root.searching) return -1;
        const s = workspaceStrip.item;
        if (!s || !workspaceStrip.visible) return -1;
        return s.desktopAt(sx, sy);
    }
    function dragMove(src, mx, my) {
        const p = src.mapToItem(grid, mx, my);
        dragX = p.x;
        dragY = p.y;
        const q = src.mapToItem(null, mx, my);
        const di = desktopAtScene(q.x, q.y);
        if (hoverDesktop !== di) {
            hoverDesktop = di;
            const s = workspaceStrip.item;
            if (s) s.dropHover = di;
        }
        // held at a screen edge (where the arrows are) -> flip pages
        let ed = 0;
        if (paged && di < 0 && openGroupId === "") {
            const m = Kirigami.Units.gridUnit * 4;
            if (q.x < m) ed = -1; else if (q.x > root.width - m) ed = 1;
        }
        if (ed !== edgeDir) edgeDir = ed;
    }
    Timer {
        id: edgeTimer
        interval: 650
        repeat: true
        running: grid.edgeDir !== 0 && grid.dragApp !== null
        onTriggered: { if (grid.edgeDir < 0) grid.prevPage(); else grid.nextPage(); }
    }
    function dragStop() {
        edgeDir = 0;
        dragApp = null;
        dragging = false;
        if (hoverDesktop !== -1) {
            hoverDesktop = -1;
            const s = workspaceStrip.item;
            if (s) s.dropHover = -1;
        }
    }
    function dropOnDesktop(app, di) {
        const s = workspaceStrip.item;
        if (!s) return;
        s.switchTo(di);
        pendingApp = app;
        launchTimer.restart();
    }
    // app dropped on the "+" tab: create a new desktop, go there, open the app there
    function dropOnNewDesktop(app) {
        const s = workspaceStrip.item;
        if (!s) return;
        pendingApp = app;
        s.addDesktop();
        newDesktopTimer.restart();
    }
    Timer {
        id: newDesktopTimer
        interval: 450
        onTriggered: {
            const s = workspaceStrip.item;
            if (!s) return;
            s.switchTo(Math.max(0, s.desktopCount - 1));
            launchTimer.restart();
        }
    }
    Timer {
        id: launchTimer
        interval: 450
        onTriggered: {
            if (grid.pendingApp) {
                const a = grid.pendingApp;
                grid.pendingApp = null;
                grid.launch(a);
            }
        }
    }

    function appMenu(a, withRemove) {
        const list = [];
        if (a.hasActions && a.actions) a.actions.forEach(x => list.push(x));
        const extra = [];
        if (usesFavs) {
            if (isFav(a.fid)) {
                extra.push({ text: i18n("Remove from favorites"), icon: "bookmark-remove", actionId: "_tomo_unfav",
                             actionArgument: { fid: a.fid } });
            } else {
                extra.push({ text: i18n("Add to favorites"), icon: "bookmark-new", actionId: "_tomo_fav",
                             actionArgument: { fid: a.fid } });
            }
        }
        if (groupsOn) {
            if (groups.length > 0) {
                extra.push({
                    text: i18n("Add to group"), icon: "folder-new",
                    subActions: groups.map(g => ({ text: g.name, icon: "folder", actionId: "_tomo_addto",
                                                   actionArgument: { fid: a.fid, gid: g.id } }))
                });
            }
            extra.push({ text: i18n("New group with this app"), icon: "folder-new", actionId: "_tomo_newgroup",
                         actionArgument: { fid: a.fid } });
            if (withRemove || inGroup(a.fid)) {
                extra.push({ text: i18n("Remove from group"), icon: "list-remove", actionId: "_tomo_ungroup",
                             actionArgument: { fid: a.fid } });
            }
        }
        if (list.length > 0 && extra.length > 0) list.push({ type: "separator" });
        return list.concat(extra);
    }

    function groupMenu(g) {
        return [
            { text: i18n("Open"), icon: "document-open", actionId: "_tomo_open", actionArgument: { gid: g.id } },
            { text: i18n("Rename"), icon: "edit-rename", actionId: "_tomo_rename", actionArgument: { gid: g.id } },
            { text: i18n("Delete group (apps stay)"), icon: "edit-delete", actionId: "_tomo_delgroup", actionArgument: { gid: g.id } }
        ];
    }

    function handleTomoAction(id, arg) {
        if (id === "_tomo_newgroup") createGroup([arg.fid]);
        else if (id === "_tomo_addto") addToGroup(arg.fid, arg.gid);
        else if (id === "_tomo_ungroup") removeFromGroup(arg.fid);
        else if (id === "_tomo_rename") showGroup(arg.gid, true);
        else if (id === "_tomo_open") showGroup(arg.gid, false);
        else if (id === "_tomo_delgroup") deleteGroup(arg.gid);
        else if (id === "_tomo_fav") addFav(arg.fid);
        else if (id === "_tomo_unfav") removeFav(arg.fid);
    }

    function runMenuAction(actionId, arg, row, mdl) {
        if (actionId.indexOf("_tomo_") === 0) { handleTomoAction(actionId, arg); return; }
        if (Tools.triggerAction(plasmoid, mdl, row, actionId, arg)) root.animatedToggle();
    }

    ActionMenu {
        id: mainMenu
        property int targetRow: -1
        property var targetModel: appsModel
        visualParent: viewport
        onActionClicked: function (actionId, arg) { grid.runMenuAction(actionId, arg, targetRow, targetModel); }
    }
    ActionMenu {
        id: memberMenu
        property int targetRow: -1
        property var targetModel: appsModel
        visualParent: sheet
        onActionClicked: function (actionId, arg) { grid.runMenuAction(actionId, arg, targetRow, targetModel); }
    }

    // ------------------------------------------------------------------ view
    Item {
        id: viewport
        anchors.fill: parent

        // ---------------- layouts 0 and 3: scrolling grid (3 adds the letter rail)
        GridView {
            id: view
            anchors { fill: parent; rightMargin: grid.railW }
            visible: !grid.paged
            clip: true
            focus: true
            model: grid.shown.length
            cellWidth: grid.cellW
            cellHeight: grid.cellH
            currentIndex: -1
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationWraps: false

            // the scrollbar only exists when there are more apps than fit in the frame
            readonly property bool scrollable: contentHeight > height + 1
            ScrollBar.vertical: ScrollBar {
                id: vbar
                policy: view.scrollable ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                interactive: true
                width: grid.sbW
                contentItem: Rectangle {
                    implicitWidth: Kirigami.Units.smallSpacing * 1.5
                    radius: width / 2
                    color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b,
                                   vbar.pressed ? 0.75 : (vbar.hovered ? 0.55 : 0.35))
                }
                background: Rectangle {
                    implicitWidth: Kirigami.Units.smallSpacing * 1.5
                    radius: width / 2
                    color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.08)
                }
            }

            Keys.onReturnPressed: grid.activate(currentIndex)
            Keys.onEnterPressed: grid.activate(currentIndex)
            Keys.onUpPressed: event => {
                if (currentIndex < 0 || currentIndex < grid.columns) {
                    currentIndex = -1;
                    grid.keyNavUp();
                    event.accepted = true;
                } else {
                    event.accepted = false;
                }
            }
            Keys.onDownPressed: event => {
                if (currentIndex < 0) {
                    currentIndex = 0;
                    event.accepted = true;
                } else if (currentIndex >= Math.floor((count - 1) / grid.columns) * grid.columns) {
                    grid.keyNavDown();
                    event.accepted = true;
                } else {
                    event.accepted = false;
                }
            }

            delegate: TomoTile {
                required property int index
                ctl: grid
                gidx: index
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            // keep the scrollbar (and letter rail) free so they can be dragged
            anchors.rightMargin: grid.paged ? 0 : grid.railW + (view.scrollable ? grid.sbW + Kirigami.Units.smallSpacing : 0)
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            property real px: 0
            property real py: 0
            property bool armed: true        // may start dragging an app (paged: after a long press)
            property bool swiping: false
            property real swipeDx: 0

            function idxAt(mx, my) {
                if (!grid.paged) return view.indexAt(mx + view.contentX, my + view.contentY);
                const lx = mx - (grid.width - grid.columns * grid.cellW) / 2;
                const ly = my - pager.headH;
                if (lx < 0 || ly < 0) return -1;
                const c = Math.floor(lx / grid.cellW);
                const r = Math.floor(ly / grid.cellH);
                if (c >= grid.columns || r >= pager.prows) return -1;
                const k = r * grid.columns + c;
                if (k >= grid.pageLen(grid.pageIndex)) return -1;
                return grid.pageStart(grid.pageIndex) + k;
            }

            function resetPress() {
                holdTimer.stop();
                grid.dragStop();
                grid.dropIdx = -1;
                grid.pressIdx = -1;
                grid.pressedNow = false;
                swiping = false;
                swipeDx = 0;
            }

            Timer { id: holdTimer; interval: 360; onTriggered: ma.armed = true }
            Timer { id: wheelLock; interval: 280 }

            onExited: grid.hoverIdx = -1

            onWheel: wheel => {
                if (!grid.paged) { wheel.accepted = false; return; }
                if (!wheelLock.running) {
                    const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
                    if (d < 0) grid.nextPage(); else if (d > 0) grid.prevPage();
                    wheelLock.restart();
                }
                wheel.accepted = true;
            }

            onPressed: mouse => {
                px = mouse.x; py = mouse.y;
                swiping = false;
                swipeDx = 0;
                armed = !grid.paged;
                if (grid.paged) holdTimer.restart();
                grid.pressedNow = true;
                grid.pressIdx = idxAt(mouse.x, mouse.y);
                if (grid.pressIdx >= 0 && !grid.paged) { view.currentIndex = grid.pressIdx; grid.forceActiveFocus(); }
                if (mouse.button === Qt.RightButton && grid.pressIdx >= 0) {
                    const t = grid.shown[grid.pressIdx];
                    if (t.kind === "app") {
                        mainMenu.targetRow = t.app.row;
                        mainMenu.targetModel = t.app.owner;
                        mainMenu.actionList = grid.appMenu(t.app, false);
                        mainMenu.open(mouse.x, mouse.y);
                    } else if (t.kind === "group") {
                        mainMenu.targetRow = -1;
                        mainMenu.actionList = grid.groupMenu(t);
                        mainMenu.open(mouse.x, mouse.y);
                    }
                }
            }

            onPositionChanged: mouse => {
                grid.hoverIdx = idxAt(mouse.x, mouse.y);
                if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
                const dx = mouse.x - px;
                const dy = mouse.y - py;

                // paged: a quick sideways move is a swipe (the page follows the finger),
                // press-and-hold lets you drag the app instead
                if (grid.paged && !grid.dragging && (!armed || grid.pressIdx < 0)) {
                    if (!swiping && Math.abs(dx) > Kirigami.Units.gridUnit && Math.abs(dx) > Math.abs(dy)) {
                        swiping = true;
                        holdTimer.stop();
                    }
                    if (swiping) {
                        const atEdge = (dx > 0 && grid.pageIndex === 0) || (dx < 0 && grid.pageIndex >= grid.pageCount - 1);
                        swipeDx = atEdge ? dx * 0.25 : dx;
                    }
                    return;
                }
                if (grid.pressIdx < 0) return;

                if (!grid.dragging && Math.hypot(dx, dy) > Kirigami.Units.gridUnit) {
                    const t = grid.shown[grid.pressIdx];
                    if (t && t.kind === "app") { grid.dragging = true; grid.dragApp = t.app; }
                }
                if (grid.dragging) {
                    grid.dragMove(ma, mouse.x, mouse.y);
                    const t2 = idxAt(mouse.x, mouse.y);
                    grid.dropIdx = (grid.hoverDesktop < 0 && grid.groupsOn && t2 !== grid.pressIdx
                                    && !grid.isFavIdx(t2) && !grid.isFavIdx(grid.pressIdx)) ? t2 : -1;
                }
            }

            onReleased: mouse => {
                if (mouse.button === Qt.LeftButton) {
                    if (grid.dragging) {
                        const q = ma.mapToItem(null, mouse.x, mouse.y);
                        const di = grid.desktopAtScene(q.x, q.y);
                        const app = grid.dragApp;
                        if (di >= 0 && app) grid.dropOnDesktop(app, di);
                        else if (di === -2 && app) grid.dropOnNewDesktop(app);
                        else grid.dropOn(grid.pressIdx, grid.dropIdx);
                    } else if (swiping) {
                        const dx = mouse.x - px;
                        const lim = Math.min(80, pager.width * 0.12);
                        if (dx < -lim) grid.nextPage(); else if (dx > lim) grid.prevPage();
                    } else if (grid.pressIdx >= 0 && grid.pressIdx === idxAt(mouse.x, mouse.y)) {
                        grid.activate(grid.pressIdx);
                    } else if (grid.pressIdx < 0 && plasmoid.configuration.closeOnBackgroundClick) {
                        root.leave();
                    }
                } else if (mouse.button === Qt.RightButton && grid.pressIdx < 0) {
                    const cpos = mapToItem(root.mainItem, mouse.x, mouse.y);
                    root.openActionMenu(cpos.x, cpos.y);
                }
                resetPress();
            }

            onCanceled: resetPress()
        }

        // A-Z layout: fast-scroll letter rail
        Item {
            id: rail
            visible: grid.azMode && grid.letters.length > 0
            z: 6
            width: grid.railW
            height: Math.min(parent.height * 0.92, grid.letters.length * Kirigami.Units.gridUnit * 1.15)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            readonly property real letterH: height / Math.max(1, grid.letters.length)
            property string current: ""

            Column {
                anchors.fill: parent
                Repeater {
                    model: grid.letters
                    delegate: PC3.Label {
                        required property var modelData
                        width: rail.width
                        height: rail.letterH
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.ch
                        font.pixelSize: Math.max(9, Math.min(Kirigami.Units.gridUnit, rail.letterH * 0.8))
                        font.bold: rail.current === modelData.ch
                        color: rail.current === modelData.ch ? drawerTheme.accentColor : drawerTheme.softTextColor
                    }
                }
            }
            MouseArea {
                id: railMa
                anchors.fill: parent
                preventStealing: true
                function jump(my) {
                    const k = Math.max(0, Math.min(grid.letters.length - 1, Math.floor(my / rail.letterH)));
                    const l = grid.letters[k];
                    if (!l) return;
                    rail.current = l.ch;
                    view.positionViewAtIndex(l.idx, GridView.Beginning);
                }
                onPressed: mouse => jump(mouse.y)
                onPositionChanged: mouse => { if (pressed) jump(mouse.y); }
                onReleased: rail.current = ""
                onCanceled: rail.current = ""
            }
        }
        Rectangle {
            visible: rail.visible && rail.current !== ""
            z: 7
            width: Kirigami.Units.gridUnit * 3.4
            height: width
            radius: grid.kawaii ? width * 0.35 : width * 0.2
            anchors.centerIn: parent
            color: drawerTheme.cardColor
            border.width: 2
            border.color: drawerTheme.accentColor
            PC3.Label {
                anchors.centerIn: parent
                text: rail.current
                font.pixelSize: parent.height * 0.55
                font.bold: true
                color: drawerTheme.textColor
            }
        }

        // ---------------- layouts 1, 2, 4: swipe pages
        Item {
            id: pager
            anchors.fill: parent
            visible: grid.paged
            z: 5
            clip: true

            readonly property real headH: Kirigami.Units.gridUnit * 2
            readonly property real dotsH: Kirigami.Units.gridUnit * 2.4
            readonly property real dockH: grid.hasDock ? grid.cellH + Kirigami.Units.gridUnit * 0.8 : 0
            readonly property int prows: Math.max(1, Math.floor((height - headH - dotsH - dockH) / grid.cellH))
            readonly property int pcap: grid.columns * prows

            PC3.Label {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                height: pager.headH
                verticalAlignment: Text.AlignVCenter
                text: grid.pages[grid.pageIndex] ? grid.pages[grid.pageIndex].title : ""
                color: drawerTheme.softTextColor
                font.bold: true
                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
            }

            Row {
                id: pageRow
                x: -grid.pageIndex * pager.width + ma.swipeDx
                Behavior on x {
                    enabled: grid.animOn && !ma.swiping
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }

                Repeater {
                    model: grid.paged ? grid.pages.length : 0
                    delegate: Item {
                        id: page
                        required property int index
                        width: pager.width
                        height: pager.height
                        readonly property var info: grid.pages[page.index]
                        readonly property int base: info ? info.start : 0
                        readonly property int len: info ? info.len : 0

                        Grid {
                            y: pager.headH
                            anchors.horizontalCenter: parent.horizontalCenter
                            columns: grid.columns
                            Repeater {
                                model: page.len
                                delegate: TomoTile {
                                    required property int index
                                    ctl: grid
                                    gidx: page.base + index
                                }
                            }
                        }

                        PC3.Label {
                            visible: page.info !== undefined && page.info.fav === true && page.len === 0
                            anchors.centerIn: parent
                            width: Math.min(parent.width * 0.6, Kirigami.Units.gridUnit * 24)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: i18n("No favorites yet. Right-click an app and choose \"Add to favorites\".")
                            color: drawerTheme.softTextColor
                        }
                    }
                }
            }

            // page dots
            Row {
                visible: grid.pageCount > 1
                anchors.bottom: parent.bottom
                anchors.bottomMargin: pager.dockH + Kirigami.Units.largeSpacing
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0
                Repeater {
                    model: grid.paged ? grid.pageCount : 0
                    delegate: Item {
                        id: dot
                        required property int index
                        width: Kirigami.Units.gridUnit * 1.4
                        height: width
                        Rectangle {
                            anchors.centerIn: parent
                            width: dot.index === grid.pageIndex ? Kirigami.Units.gridUnit * 0.7 : Kirigami.Units.gridUnit * 0.5
                            height: width
                            radius: width / 2
                            color: dot.index === grid.pageIndex ? drawerTheme.accentColor
                                   : Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.3)
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: grid.pageIndex = dot.index
                        }
                    }
                }
            }

            // layout 2: favorites dock at the bottom of every page
            Rectangle {
                id: dock
                visible: grid.hasDock
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Kirigami.Units.smallSpacing
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(grid.cellW * 3, dockRow.width + Kirigami.Units.gridUnit * 2)
                height: pager.dockH - Kirigami.Units.smallSpacing
                radius: grid.kawaii ? height * 0.32 : height * 0.2
                color: drawerTheme.cardColor
                border.width: 1
                border.color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.18)

                readonly property var dockTiles: grid.favTiles.slice(0, Math.max(1, grid.columns))

                PC3.Label {
                    visible: dock.dockTiles.length === 0
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.gridUnit * 2
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: i18n("Dock: right-click an app and choose \"Add to favorites\"")
                    color: drawerTheme.softTextColor
                }
                Row {
                    id: dockRow
                    anchors.centerIn: parent
                    Repeater {
                        model: dock.dockTiles
                        delegate: Item {
                            id: dcell
                            required property int index
                            required property var modelData
                            width: grid.cellW
                            height: grid.cellH
                            TomoTile {
                                ctl: grid
                                gidx: -1000 - dcell.index
                                override: dcell.modelData
                                forceHover: dockMa.containsMouse
                            }
                            MouseArea {
                                id: dockMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: mouse => {
                                    const a = dcell.modelData.app;
                                    if (mouse.button === Qt.RightButton) {
                                        mainMenu.targetRow = a.row;
                                        mainMenu.targetModel = a.owner;
                                        mainMenu.actionList = grid.appMenu(a, false);
                                        const p = dcell.mapToItem(viewport, mouse.x, mouse.y);
                                        mainMenu.open(p.x, p.y);
                                    } else {
                                        grid.launch(a);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // icon that follows the pointer while dragging an app (also over the desktop strip)
    Rectangle {
        id: ghost
        visible: grid.dragApp !== null
        z: 100
        width: grid.tileSize * 0.9
        height: width
        radius: grid.kawaii ? width * 0.3 : width * 0.18
        x: grid.dragX - width / 2
        y: grid.dragY - height / 2
        color: drawerTheme.cardColor
        border.width: 2
        border.color: drawerTheme.accentColor
        scale: grid.hoverDesktop >= 0 ? 0.8 : 1.1
        Behavior on scale { enabled: grid.animOn; NumberAnimation { duration: 140 } }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.62
            height: width
            animated: false
            source: grid.dragApp ? grid.dragApp.icon : ""
        }
    }

    // ------------------------------------------------- group / category sheet
    Item {
        id: popup
        anchors.fill: parent
        z: 50
        readonly property bool shown: grid.openGroup !== null
        readonly property bool isGroup: grid.openGroup !== null && grid.openGroup.kind === "group"
        visible: opacity > 0
        opacity: shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: grid.animOn ? 180 : 0 } }

        // dim layer over the whole drawer (the grid frame is narrower than the screen)
        Rectangle {
            anchors.centerIn: parent
            width: root.width * 2
            height: root.height * 2
            color: Qt.rgba(drawerTheme.backgroundColor.r, drawerTheme.backgroundColor.g, drawerTheme.backgroundColor.b, 0.55)
        }
        MouseArea {
            anchors.centerIn: parent
            width: root.width * 2
            height: root.height * 2
            onClicked: grid.openGroupId = ""
        }

        Rectangle {
            id: sheet
            width: Math.min(popup.width * 0.92, grid.cellW * 4 + Kirigami.Units.gridUnit * 5)
            height: col.implicitHeight + Kirigami.Units.gridUnit * 2
            anchors.centerIn: parent
            radius: grid.kawaii ? 32 : 18
            color: Qt.rgba(drawerTheme.backgroundColor.r, drawerTheme.backgroundColor.g, drawerTheme.backgroundColor.b, 0.97)
            border.width: 1
            border.color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.2)
            scale: popup.shown ? 1 : 0.85
            Behavior on scale {
                enabled: grid.animOn
                NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }
            MouseArea { anchors.fill: parent }   // swallow clicks

            Column {
                id: col
                x: Kirigami.Units.gridUnit
                y: Kirigami.Units.gridUnit
                width: parent.width - Kirigami.Units.gridUnit * 2
                spacing: Kirigami.Units.largeSpacing

                TextField {
                    id: nameField
                    width: parent.width
                    readOnly: !popup.isGroup
                    horizontalAlignment: TextInput.AlignHCenter
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 4
                    font.bold: true
                    color: drawerTheme.textColor
                    placeholderText: i18n("Group name")
                    placeholderTextColor: drawerTheme.softTextColor
                    selectByMouse: true
                    onAccepted: {
                        if (popup.isGroup) grid.renameGroup(grid.openGroupId, text);
                        focus = false;
                        view.forceActiveFocus();
                    }
                    onEditingFinished: if (popup.isGroup) grid.renameGroup(grid.openGroupId, text)
                    background: Rectangle {
                        color: (nameField.activeFocus && !nameField.readOnly)
                               ? Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.1) : "transparent"
                        radius: height / 2
                    }
                    Connections {
                        target: grid
                        function onOpenGroupIdChanged() { nameField.text = grid.openGroup ? grid.openGroup.name : ""; }
                    }
                }

                Flickable {
                    id: fl
                    width: parent.width
                    height: Math.min(flow.implicitHeight, Math.max(grid.cellH, grid.height * 0.9 - Kirigami.Units.gridUnit * 9))
                    contentWidth: width
                    contentHeight: flow.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    readonly property real reserve: Kirigami.Units.gridUnit * 1.6
                    ScrollBar.vertical: ScrollBar {
                        id: sheetBar
                        policy: fl.contentHeight > fl.height + 1 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        interactive: true
                        width: grid.sbW
                        contentItem: Rectangle {
                            implicitWidth: Kirigami.Units.smallSpacing * 1.5
                            radius: width / 2
                            color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b,
                                           sheetBar.pressed ? 0.75 : (sheetBar.hovered ? 0.55 : 0.35))
                        }
                        background: Rectangle {
                            implicitWidth: Kirigami.Units.smallSpacing * 1.5
                            radius: width / 2
                            color: Qt.rgba(drawerTheme.textColor.r, drawerTheme.textColor.g, drawerTheme.textColor.b, 0.08)
                        }
                    }

                    Flow {
                        id: flow
                        x: fl.reserve / 2
                        width: fl.width - fl.reserve
                        Repeater {
                            model: grid.openGroup ? grid.openGroup.members : []
                            delegate: Item {
                                id: m
                                required property var modelData
                                width: Math.floor(flow.width / Math.max(1, Math.floor(flow.width / (grid.cellW * 0.9))))
                                height: grid.cellH * 0.95
                                Rectangle {
                                    id: mcard
                                    width: grid.tileSize * 0.85
                                    height: width
                                    y: 4
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    radius: grid.kawaii ? width * 0.3 : width * 0.18
                                    color: drawerTheme.cardColor
                                    scale: mma.containsMouse ? 1.08 : 1
                                    Behavior on scale {
                                        enabled: grid.animOn
                                        NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 2 }
                                    }
                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: parent.width * 0.62
                                        height: width
                                        animated: false
                                        source: m.modelData.icon
                                    }
                                }
                                PC3.Label {
                                    anchors { top: mcard.bottom; topMargin: 6; left: parent.left; right: parent.right }
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: m.modelData.label
                                    color: drawerTheme.textColor
                                }
                                MouseArea {
                                    id: mma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                                    property real px: 0
                                    property real py: 0
                                    property bool moved: false

                                    onPressed: mouse => { px = mouse.x; py = mouse.y; moved = false; }
                                    onPositionChanged: mouse => {
                                        if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
                                        if (!moved && Math.hypot(mouse.x - px, mouse.y - py) > Kirigami.Units.gridUnit) {
                                            moved = true;
                                            grid.dragApp = m.modelData;
                                        }
                                        if (moved) grid.dragMove(mma, mouse.x, mouse.y);
                                    }
                                    onReleased: mouse => {
                                        if (moved) {
                                            const q = mma.mapToItem(null, mouse.x, mouse.y);
                                            const di = grid.desktopAtScene(q.x, q.y);
                                            const app = grid.dragApp;
                                            grid.dragStop();
                                            moved = false;
                                            if (di >= 0 && app) grid.dropOnDesktop(app, di);
                                            else if (di === -2 && app) grid.dropOnNewDesktop(app);
                                        } else if (mouse.button === Qt.RightButton) {
                                            memberMenu.targetRow = m.modelData.row;
                                            memberMenu.targetModel = m.modelData.owner;
                                            memberMenu.actionList = grid.appMenu(m.modelData, popup.isGroup);
                                            const p = m.mapToItem(sheet, mouse.x, mouse.y);
                                            memberMenu.open(p.x, p.y);
                                        } else if (mouse.button === Qt.LeftButton) {
                                            grid.launch(m.modelData);
                                        }
                                    }
                                    onCanceled: { moved = false; grid.dragStop(); }
                                }
                            }
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Kirigami.Units.largeSpacing
                    Button {
                        visible: popup.isGroup
                        text: i18n("Delete group")
                        icon.name: "edit-delete"
                        onClicked: grid.deleteGroup(grid.openGroupId)
                    }
                    Button {
                        text: i18n("Done")
                        icon.name: "dialog-ok"
                        onClicked: grid.openGroupId = ""
                    }
                }
            }
        }

        onShownChanged: if (shown) nameField.text = grid.openGroup ? grid.openGroup.name : ""
    }
}
