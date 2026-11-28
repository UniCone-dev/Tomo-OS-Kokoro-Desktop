# Changelog

## 1.3.0 - 2026-11-28  (final clean release)

**Changed**
- Source base is your own latest source tree (`Tomo-OS-Kokoro-source-code`), so **Kokoro Aurora v2.3** (Light/Dark **Auto**) is kept. The previous 1.2.0 package had accidentally gone back to v2.2, which is why the window decoration had to be set by hand for Tomo Dark.
- Tomo Light and Tomo Dark Global Themes are now self-contained: complete `defaults`, bundled `colors` file, Kokoro Aurora decoration + button layout, splash, and a layout script that also sets the wallpaper.
- Tomo Fuji Sakura **Day** / **Night** wallpapers added and made the default wallpaper of Tomo Light / Tomo Dark.
- Installer split into its own folder (`installer/`). All themes live in `themes/`. Raw drop-in source is shipped separately as `Source-Code`.
- `install.sh --system` now activates the Tomo Kokoro SDDM login screen (`--no-sddm-activate` to skip); `--plymouth light|dark` optionally activates a boot splash.
- `apply.sh` also sets the matching wallpaper (`--no-wallpaper` to skip) and sets the decoration to Auto.

**Removed (as requested)**
- Old Tomo Drawer 0.4.0 (replaced by 0.5.1, which was already the supplied version).
- Old Plasma styles `Kokoro` and `Kokoro-Dark`; old Global Themes `org.kokoro.light` / `org.kokoro.dark`.
- Old TomoOS QML decorations and old Aurorae SVG decorations (`Kokoro*`). The installer also removes these from machines that still have them.
- The `archive/` tree of superseded assets (it held ~40 MB of old packages).

**Nothing else was removed.** Every other file from your source tree is byte-for-byte identical (see `docs/VERIFICATION-VS-SOURCE.md`).

## 1.2.0 - 2026-11-28
Global themes renamed to Tomo Light / Tomo Dark, Tomo Drawer 0.5.1, Kokoro Aurora v2.2, installers grouped.

## 1.1.0
TomoSoft application style and settings app.

## 1.0.1
Fixed defaults; packaged Kokoro Plasma styles / Aurorae themes.

## 1.0.0
First unified release.
