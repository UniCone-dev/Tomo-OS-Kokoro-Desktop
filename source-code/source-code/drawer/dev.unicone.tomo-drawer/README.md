# Tomo Drawer

GNOME-overview-inspired application drawer for KDE Plasma 6 and Tomo OS.

## Layouts

0. **GNOME** — one scrolling application grid; categories are folders.
1. **Android pages** — favourites page followed by category pages.
2. **Android pages + dock** — category pages with favourites in a dock.
3. **Android A-Z** — vertical application list with a letter rail.
4. **Android folder pages** — favourites page followed by category-folder pages.

Paged layouts support swipe, mouse wheel, page dots, arrow keys and the
on-screen arrows. Applications can be dragged between pages or to a virtual
desktop in the desktop strip.

## Windows overview and the Super key

The Super key (and a click on the launcher button in the panel) cycles through three states:

1. **Windows overview** – the virtual desktop tabs become big, the windows of the selected desktop are shown below them.
2. **Apps** – the normal application drawer (everything works as before).
3. **Closed.**

(*Settings → Look & Behaviour → Super key / launcher button* swaps the order: apps first, then windows.
The overview can be switched off completely; the *Windows / Apps* buttons next to the search field switch the view with the mouse.)

Moving windows between desktops – in the overview **and** in the small desktop strip of the apps view:
press, hold and drag a window onto another desktop tab and release it – the window moves to that desktop.
Drop it on the **+** tab and it gets a brand new desktop. Dropping an *app* on a tab (or on **+**) opens it on that desktop.
Click a window to jump to it, click the x (or middle-click) to close it. Clicking a tab in the overview only switches the
view to that desktop; clicking an application in the drawer opens it on the current desktop as usual.

## Switching virtual desktops

*Settings → Look & Behaviour → Desktop switch* (on by default): the drawer closes by itself as soon as you switch to another
virtual desktop, so the next press of the Super key / launcher opens it instantly on the new desktop.
If you turn it off, the drawer stays open on the new desktop and the launcher button re-opens it fresh there
(it no longer needs a first press just to close the old one).

## Plasma versions

Written for the Plasma 6 API (`X-Plasma-API-Minimum-Version` 6.0, no upper limit). It uses the Plasma 6 `org.kde.*` QML modules
only and no features that were added after 6.0. Because Kicker's private module (`org.kde.plasma.private.kicker`) can change in
any release, please report problems on a new 6.x release together with the `plasmashell` log.

## Features

- Category and user-created folders
- Custom background images with optional blur and adaptive colours
- Plasma, Kawaii and Simple visual styles
- Virtual desktop strip and desktop management, windows overview, drag windows between desktops
- Slide, zoom and fade opening animations
- Optional screen-edge handle and search
- Configurable layout, categories, desktop strip and appearance

## Installation and removal

Tomo Drawer is installed together with the full Kokoro package by the **single
root-level** scripts:

```bash
./install.sh
./uninstall.sh
```

For a system-wide Tomo OS image, use `sudo ./install.sh --system` and
`sudo ./uninstall.sh --system` from the project root. Do not run an additional
installer from this directory.

After installation, enter desktop or panel edit mode → **Add Widgets** → search
for **Tomo Drawer**.

## Debugging

```bash
plasmashell --replace 2>&1 | grep -i -E 'qml|tomo|drawer'
```

## Credits and licence

Author: **UniCone-dev** — https://github.com/UniCone-dev

Tomo Drawer is licensed under **GPL-2.0-or-later**. It is a derivative work
based on Plasma Drawer by Connor Popp and Kicker by KDE. See `NOTICE` and
`COPYING`; original copyright notices in source files must remain intact.
