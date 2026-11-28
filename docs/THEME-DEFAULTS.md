# What each Global Theme sets

| KDE setting | Tomo Light | Tomo Dark |
|---|---|---|
| Colours | Tomo OS Mint Light | Tomo OS Sky Dark |
| Plasma Style | Tomo Light | Tomo Dark |
| Window Decorations | Kokoro Aurora | Kokoro Aurora |
| Icons | Kokoro | Kokoro-Dark |
| Cursors | Breeze | Breeze |
| Splash Screen | Tomo Light | Tomo Dark |
| Login Screen (SDDM) | Tomo Kokoro | Tomo Kokoro |
| Wallpaper | Tomo Fuji Sakura (Day) | Tomo Fuji Sakura (Night) |

Kokoro Aurora defaults: Mint palette, Appearance Auto, corner radius 18, titlebar 40, border 8, Gradient header,
header opacity 100, body opacity 92, buttons 30, button icons 35, spacing 3, title 9 pt left-aligned, padding 9, inactive dim 40.
Titlebar buttons: menu on the left; all-desktops, minimise, close on the right. For a maximise button too, set
`ButtonsOnRight=SIAX` in System Settings > Window Decorations > Configure Titlebar Buttons.

## Why the desktop layout and wallpaper need one extra tick

When you apply a Global Theme, KDE asks which parts to apply. Tick **Desktop and window layout** to also get the floating
top bar, dock, widgets and the Fuji wallpaper. `installer/apply.sh light|dark` does all of this in one step.
The **login screen** and **boot splash** are system settings; `sudo installer/install.sh --system` handles them.
