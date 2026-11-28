# Validation report - 1.3.0

| Check | Result |
|---|---|
| JSON metadata (18 files) | all valid, Ids match folders |
| SVG files (2,256) | all well-formed |
| Colour schemes (23) | all complete |
| Global Theme defaults point to real files | yes - scheme, icons, plasma style, splash exist for Light and Dark |
| Layout script, wallpaper installed | sets `org.kde.image` with the Fuji wallpaper (Light: Day, Dark: Night) |
| Layout script, wallpaper missing | falls back to `org.kokoro.dynamic` |
| `bash -n` on the three scripts | pass |
| User install + uninstall (sandbox) | 64 items installed, 64 removed, 0 files left |
| System install via DESTDIR | SDDM theme + `99-tomo-kokoro.conf` written; `--no-sddm-activate` skips it |
| `apply.sh dark` with stubbed KDE tools | calls lookandfeel, colour scheme, desktop theme, decoration Auto, wallpaper in order |
| Files identical to your source tree | 2,416 of 2,422 (the 6 others are the Global Theme files, see `VERIFICATION-VS-SOURCE.md`) |

Not done here (no KDE desktop available): live rendering on Plasma 6.0 / 6.7 / 6.8, SDDM preview, boot test.
