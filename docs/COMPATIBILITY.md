# KDE Plasma compatibility

**Target: KDE Plasma 6.0 and every newer 6.x release, including 6.7 and 6.8** (Plasma 6.8 was released on 14 October 2026; it is Wayland-only, which this project does not depend on - nothing here uses X11 tools).
Plasma 5 is **not** supported; the installer refuses to run on it.

## How this was checked

The build environment has no KDE desktop, so these are **static and sandbox checks**, not a live Plasma test:

- every `metadata.json` parses and each `Id` matches its folder name (18 files);
- all 2,256 SVG files are well-formed XML; all 23 colour schemes contain the groups Plasma needs;
- every QML file only imports Qt 6 / KDE Frameworks 6 modules (no Qt5 `QtGraphicalEffects`, no removed `PlasmaCore.DataSource` / `Units`);
- both layout scripts were executed in a mock Plasma scripting environment (wallpaper found / wallpaper missing);
- `install.sh`, `apply.sh` and `uninstall.sh` were run in a sandbox (user install, uninstall, DESTDIR system install, dry-run, apply with stubbed KDE tools).

Please do one final visual check on your own machine (Global Theme apply, window decoration, drawer, SDDM preview) before publishing.

## Per component

| Component | Mechanism | Needs | Risk on 6.0 -> 6.8 |
|---|---|---|---|
| Global Themes (Tomo Light / Dark) | Plasma LookAndFeel package, API 2 | - | Low |
| Plasma styles (TomoLight / TomoDark) | Plasma/Theme SVG packages | - | Low |
| Colour schemes (23) | `.colors` files | - | Low |
| Icons (Kokoro, Kokoro-Dark) | freedesktop icon themes | - | Low |
| Kokoro Aurora 2.3 | KWin Aurorae QML decoration | KWin 6 | Low-medium (QML decoration API is stable but is the first thing to re-check after a KWin major update) |
| Tomo Drawer 0.5.1 | Plasma applet, uses `org.kde.plasma.private.kicker` | `qml6-module-qt5compat-graphicaleffects`, `kquickcontrolsaddons` | Medium - Kicker is a private Plasma module |
| Widgets (Clock, Weather, Notes, Photo Frame) | Plasma applets | Notes uses `plasma5support` | Low-medium |
| Kokoro Dynamic wallpaper plugin | Plasma wallpaper plugin | - | Low |
| SDDM Tomo Kokoro | Qt6 SDDM theme | SDDM 0.21+ with Qt 6 greeter | Low |
| Plymouth (tomo, tomo-dark) | Plymouth script theme | plymouth | Low |
| TomoSoft application style | Qt6 C++ style plugin (built on install) | cmake, C++ compiler, `qt6-base-dev` | Medium - rebuilt against your Qt, optional |
| Konsole skins | profiles + colour schemes | - | Low |

## Debian / Tomo OS packages

```bash
sudo apt install qml6-module-qt5compat-graphicaleffects      # Tomo Drawer
sudo apt install build-essential cmake qt6-base-dev          # only for the optional TomoSoft style
```
