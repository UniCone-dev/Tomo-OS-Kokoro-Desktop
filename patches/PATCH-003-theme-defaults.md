# PATCH-003 - Theme defaults

| Setting | Tomo Light | Tomo Dark |
|---|---|---|
| Colours | Tomo OS Mint Light | Tomo OS Sky Dark |
| Plasma style | TomoLight | TomoDark |
| Window decoration | Kokoro Aurora (QML) | Kokoro Aurora (QML) |
| Titlebar buttons | menu left; all-desktops, minimise, close right | same |
| Icons | Kokoro | Kokoro-Dark |
| Cursor | Breeze | Breeze |
| Splash screen | Tomo Light (bundled) | Tomo Dark (bundled) |
| Wallpaper | Tomo Fuji Sakura (Day) | Tomo Fuji Sakura (Night) |
| Login screen (SDDM) | Tomo Kokoro | Tomo Kokoro |
| Application style | Breeze (TomoSoft optional) | Breeze (TomoSoft optional) |

Login screen and boot splash are system-level in KDE, so a Global Theme cannot set them. `install.sh --system` does it.
