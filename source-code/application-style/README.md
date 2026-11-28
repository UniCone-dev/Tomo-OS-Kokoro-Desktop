# TomoSoft - application style for Qt6 / KDE Plasma 6

A native **Qt6 widget style plugin** (no Kvantum, no Kvantum Manager, no stylesheet). Soft **neumorphic** by default:
surfaces are the colour of the window, raised parts have a light shadow up-left and a dark one down-right,
fields and pressed buttons are pressed *into* the surface. One accent colour, no rainbow gradients.
KDE apps (Widgets and QtQuick via qqc2-desktop-style) use it like any other style.

Made by **UniCone-dev**, MIT License. Original code - it does not copy WhiteSur-kde or Breeze.

## What is animated

Hover fade, press-in (raised -> inset), check/radio fill, focus ring and glow, slider knob growth, scroll bars that
widen when you approach them, tab pill, animated progress bars (including the busy animation), menu hover pill.

## Colours: automatic, or yours

* **Automatic (default):** surface, shadows, highlights and accent are all derived from the active Plasma colour scheme,
  so the style follows light/dark and your accent (Kokoro Mint, Sakura, Lavender, Sky ...) without any setup.
* **Manual:** pick an accent, roundness, depth, shadow softness, contrast, menu/tooltip opacity, scroll bar width,
  control height, spacing, animation speed, glow on/off in **tomosoft-settings** (launcher entry "TomoSoft Style Settings").
  Values live in `~/.config/tomosoftrc`; running apps reload the file instantly.

```ini
[General]
Accent=auto          ; or #7fd0b0
Radius=12            ; 0 .. 24
Depth=55             ; 0 .. 100   neumorphic depth
Softness=50          ; 0 .. 100   shadow blur
Contrast=50          ; 0 .. 100   shadow / highlight strength
MenuOpacity=100      ; 30 .. 100  menus + tooltips (needs a compositor)
ScrollbarWidth=10    ; 6 .. 20
ControlHeight=36     ; 28 .. 48
Spacing=6            ; 2 .. 14
Animations=true
AnimationSpeed=160   ; ms
Glow=true
```

## Build and install

`./install.sh` in the package root does this for you (user: `~/.local/lib/qt6/plugins/styles/tomosoft.so` plus a Plasma
session env script; `--system`: the system Qt plugin folder). Needs:

```bash
sudo apt install build-essential cmake qt6-base-dev
```

By hand: `cmake -S components/app-style -B build && cmake --build build`, copy `build/tomosoft.so` to a Qt `styles/` plugin
folder, then select **tomosoft** under System Settings > Appearance > Application Style, or `./apply.sh light`.
Try it without installing: `QT_STYLE_OVERRIDE=tomosoft` with `QT_PLUGIN_PATH` pointing at the folder that contains `styles/`.

## Layout of the code

| File | Role |
|---|---|
| `src/TomoSoftStyle.cpp/.h` | QProxyStyle over Fusion: painting, animations, metrics |
| `src/TomoConfig.cpp/.h` | settings file, defaults, clamping |
| `src/BoxBlur.h` | Qt-free blur for the shadows (unit-tested) |
| `src/Plugin.cpp`, `tomosoft.json` | Qt style plugin entry |
| `src/SettingsMain.cpp` | `tomosoft-settings`, live preview + presets |

## Status

Written against the Qt 6 API without a Qt6 toolchain available, so it has **not been compiled or looked at on screen yet**.
Only the blur code and the install/apply/uninstall scripts were run. Expect to fix a compile error or a visual detail on the
first build; the build log is saved to `~/.local/state/tomo-kokoro/style-build.log` when `install.sh` builds it.
