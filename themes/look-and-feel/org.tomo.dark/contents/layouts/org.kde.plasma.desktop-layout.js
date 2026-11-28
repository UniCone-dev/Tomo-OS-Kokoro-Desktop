// Tomo OS - Kokoro Desktop layout for KDE Plasma 6 (6.0 and newer).
// Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev> - MIT License
//
// Matches the reference desktop: floating top bar, floating bottom dock with the
// Tomo Drawer, and the Clock / Weather / Notes / Photo Frame widgets on the desktop.
// Every optional property is wrapped in try/catch so older and newer Plasma 6
// releases that lack one of them still build the rest of the layout.

function attempt(fn) { try { fn(); } catch (e) { /* property not available in this Plasma 6 release */ } }

// ---------------------------------------------------------------- top bar
var topPanel = new Panel;
topPanel.location = "top";
topPanel.height = Math.max(2 * gridUnit, Math.floor(gridUnit * 2.6));
attempt(function () { topPanel.alignment = "left"; });
attempt(function () { topPanel.lengthMode = "fill"; });
attempt(function () { topPanel.floating = true; });
attempt(function () { topPanel.opacity = "adaptive"; });
topPanel.addWidget("org.kde.plasma.bluetooth");
topPanel.addWidget("org.kde.plasma.notifications");
topPanel.addWidget("org.kde.milou");
topPanel.addWidget("org.kde.plasma.volume");
topPanel.addWidget("org.kde.plasma.keyboardlayout");
topPanel.addWidget("org.kde.plasma.panelspacer");
topPanel.addWidget("org.kde.plasma.mediacontroller");
topPanel.addWidget("org.kde.plasma.battery");
topPanel.addWidget("org.kde.plasma.lock_logout");

// ---------------------------------------------------------------- bottom dock
var dock = new Panel;
dock.location = "bottom";
dock.height = 2 * Math.floor(gridUnit * 3.2 / 2);
attempt(function () { dock.alignment = "center"; });
attempt(function () { dock.lengthMode = "fit"; });
attempt(function () { dock.floating = true; });
attempt(function () { dock.opacity = "adaptive"; });

var tasks = dock.addWidget("org.kde.plasma.icontasks");
attempt(function () {
    tasks.currentConfigGroup = ["General"];
    // Launchers whose .desktop file is not installed are simply not shown.
    tasks.writeConfig("launchers",
        "applications:systemsettings.desktop,applications:org.kde.discover.desktop," +
        "preferred://filemanager,applications:librewolf.desktop,applications:firefox-esr.desktop," +
        "applications:org.kde.konsole.desktop");
});

// Use the Tomo Drawer when it is installed, otherwise the standard launcher.
var haveDrawer = true;
attempt(function () { haveDrawer = knownWidgetTypes.indexOf("dev.unicone.tomo-drawer") >= 0; });
var drawer = dock.addWidget(haveDrawer ? "dev.unicone.tomo-drawer" : "org.kde.plasma.kickoff");
attempt(function () {
    drawer.currentConfigGroup = ["General"];
    drawer.writeConfig("favoriteApps",
        "[\"org.kde.discover.desktop\",\"org.kde.dolphin.desktop\",\"firefox-esr.desktop\"," +
        "\"org.kde.kate.desktop\",\"org.kde.konsole.desktop\",\"systemsettings.desktop\"]");
    drawer.writeConfig("favoritesSeeded", "true");
    if (haveDrawer) drawer.writeConfig("uiStyle", "0");
});

// ---------------------------------------------------------------- desktop
var WALLPAPER_ID = "TomoFujiSakuraNight";
var WALLPAPER_FILE = "2048x1152.png";

// Look for the bundled wallpaper in the user's and in the system wallpaper folders.
function findWallpaper() {
    var rel = "wallpapers/" + WALLPAPER_ID + "/contents/images/" + WALLPAPER_FILE;
    var cands = [];
    attempt(function () { cands.push(userDataPath("data", rel)); });
    attempt(function () { cands.push(userDataPath() + "/.local/share/" + rel); });
    cands.push("/usr/share/" + rel);
    cands.push("/usr/local/share/" + rel);
    for (var n = 0; n < cands.length; n++) {
        var ok = false;
        attempt(function () { ok = fileExists(cands[n]); });
        if (ok) return cands[n];
    }
    return "";
}
var wallpaperPath = findWallpaper();

var ds = desktops();
for (var i = 0; i < ds.length; i++) {
    var d = ds[i];
    if (wallpaperPath !== "") {
        d.wallpaperPlugin = "org.kde.image";
        attempt(function () {
            d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
            d.writeConfig("Image", "file://" + wallpaperPath);
            d.writeConfig("FillMode", "2");
        });
    } else {
        // Wallpaper pack not installed: fall back to the animated Kokoro wallpaper.
        d.wallpaperPlugin = "org.kokoro.dynamic";
        attempt(function () {
            d.currentConfigGroup = ["Wallpaper", "org.kokoro.dynamic", "General"];
            d.writeConfig("Animate", "true");
            d.writeConfig("Intensity", "100");
            d.writeConfig("Mode", "dark");
        });
    }

    // x, y, width, height are in grid units (1920x1080 reference screen)
    d.addWidget("com.tomo.kokoro.clock",     gridUnit * 47.1, gridUnit * 0,    gridUnit * 14.2, gridUnit * 8.9);
    d.addWidget("com.tomo.kokoro.weather",   gridUnit * 89.8, gridUnit * 0.9,  gridUnit * 15.1, gridUnit * 11.6);
    d.addWidget("com.tomo.kokoro.notes",     gridUnit * 1.8,  gridUnit * 30.2, gridUnit * 17.8, gridUnit * 14.2);
    d.addWidget("com.tomo.kokoro.slideshow", gridUnit * 86.2, gridUnit * 16.9, gridUnit * 19.6, gridUnit * 28.4);

    attempt(function () {
        d.currentConfigGroup = ["General"];
        d.writeConfig("iconSize", "4");
        d.writeConfig("sortMode", "-1");
        d.writeConfig("positions", "{\"1920x1080\":[\"3\",\"11\",\"desktop:/libreoffice-math.desktop\",\"0\",\"4\",\"desktop:/libreoffice-draw.desktop\",\"0\",\"3\",\"desktop:/org.kde.krita.desktop\",\"1\",\"4\",\"desktop:/libreoffice-calc.desktop\",\"0\",\"2\",\"desktop:/libreoffice-startcenter.desktop\",\"1\",\"3\",\"desktop:/libreoffice-impress.desktop\",\"2\",\"4\",\"desktop:/org.kde.kolourpaint.desktop\",\"0\",\"1\",\"desktop:/org.kde.kate.desktop\",\"1\",\"2\",\"desktop:/gimp.desktop\",\"0\",\"0\"]}");
    });
}
