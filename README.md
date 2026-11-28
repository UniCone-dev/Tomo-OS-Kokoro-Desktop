<div align="center">

# Tomo OS - Kokoro Desktop

**Soft, neumorphic desktop theme for KDE Plasma 6**

![Version](https://img.shields.io/badge/version-1.3.0-7bd8c3?style=for-the-badge)
![Plasma](https://img.shields.io/badge/KDE_Plasma-6.0_%E2%86%92_6.8-3daee9?style=for-the-badge&logo=kde&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-f4a8c7?style=for-the-badge)
![Wayland](https://img.shields.io/badge/Wayland-ready-8aa4ff?style=for-the-badge)

<img src="docs/previews/desktop-light.png" width="49%" alt="Tomo Light"/> <img src="docs/previews/desktop-dark.png" width="49%" alt="Tomo Dark"/>

*Tomo Light - Tomo Dark*

</div>

---

## Highlights

- **Two complete Global Themes** - *Tomo Light* and *Tomo Dark*. One click applies colours, Plasma style, window decoration, icons, splash and wallpaper.
- **Kokoro Aurora** window decoration with animated buttons; follows the colour scheme (Light / Dark **Auto**).
- **Tomo Drawer 0.5.1** app launcher with Windows Overview.
- **Kokoro** icon themes (light and dark), **23 colour schemes**, Konsole skins.
- **Tomo Fuji Sakura** Day / Night wallpapers plus the animated *Kokoro Dynamic* wallpaper plugin.
- **Tomo Kokoro** SDDM login screen and two Plymouth boot splashes.
- Desktop widgets: Clock, Weather, Notes, Photo Frame.
- Optional **TomoSoft** Qt6 application style.

## Default look

| KDE setting | Tomo Light | Tomo Dark |
|---|---|---|
| Global Theme | Tomo Light | Tomo Dark |
| Colours | Tomo OS Mint Light | Tomo OS Sky Dark |
| Plasma Style | Tomo Light | Tomo Dark |
| Window Decorations | Kokoro Aurora | Kokoro Aurora |
| Icons | Kokoro | Kokoro-Dark |
| Splash Screen | Tomo Light | Tomo Dark |
| Wallpaper | Fuji Sakura - Day | Fuji Sakura - Night |
| Login Screen (SDDM) | Tomo Kokoro | Tomo Kokoro |

## Install

```bash
git clone https://github.com/UniCone-dev/Tomo-OS-Kokoro-Desktop.git   # <- use your own repository URL
cd Tomo-OS-Kokoro/installer
./install.sh          # installs to ~/.local/share
./apply.sh light      # or: ./apply.sh dark
```

System-wide, including the SDDM login screen:

```bash
sudo ./install.sh --system
```

Remove everything again (your previous settings are restored): `./uninstall.sh`

> **Manual install:** copy the folders from `themes/` into `~/.local/share/`
> (`look-and-feel` and `plasma-style` go into `plasma/`, see `installer/install.sh` for the exact map).
> In *Apply Global Theme*, tick **Desktop and window layout** to also get the panels, widgets and wallpaper.

## Compatibility

KDE Plasma **6.0 - 6.8** (Wayland; X11 sessions on 6.0 - 6.7). Plasma 5 is not supported. Details, requirements and what was verified: [`docs/COMPATIBILITY.md`](docs/COMPATIBILITY.md).

Tomo Drawer needs `qml6-module-qt5compat-graphicaleffects` (Debian / Ubuntu).

## Repository layout

```text
installer/   install.sh - apply.sh - uninstall.sh
themes/      global themes, plasma styles, colours, decoration, icons, wallpapers,
             widgets, drawer, SDDM, Plymouth, Konsole, application style, branding
patches/     numbered patch notes + diffs
docs/        compatibility, defaults, verification, previews
tools/       generator scripts
```

## Each part on its own

Every theme can also be installed alone from the KDE Store / OpenDesktop.org: Global Themes, Plasma styles, colour schemes, Kokoro Aurora, icons, SDDM, Plymouth, wallpapers, Tomo Drawer, widgets.

## Credits and licence

Created by [UniCone-dev](https://github.com/UniCone-dev). MIT licensed (`LICENSE`).
Tomo Drawer includes GPL-2.0-or-later code derived from Plasma Drawer and Kicker; wallpaper licensing and the Open-Meteo credit are in [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md).
Changes in this release: [`CHANGELOG.md`](CHANGELOG.md), [`patches/INDEX.md`](patches/INDEX.md).
