# Verification against your uploaded source tree

Compared: `Tomo-OS-Kokoro-source-code.tar.gz` (your upload, 2422 files) against this release's `themes/` folder.

- **2416 of 2422 files are byte-for-byte identical** (SHA-256), including 2279 PNG / JPG / SVG images and logos. No image was re-compressed, resized or re-generated - there is **no quality loss**.
- **6 files modified** (listed below) and **0 files removed**.
- 110 files added (listed by group below).

## Modified files

- `look-and-feel/org.tomo.dark/contents/defaults`
- `look-and-feel/org.tomo.dark/contents/layouts/org.kde.plasma.desktop-layout.js`
- `look-and-feel/org.tomo.dark/metadata.json`
- `look-and-feel/org.tomo.light/contents/defaults`
- `look-and-feel/org.tomo.light/contents/layouts/org.kde.plasma.desktop-layout.js`
- `look-and-feel/org.tomo.light/metadata.json`

## Removed files

- none (the old `*.js.original` layout backups were kept)

## Added files

- `branding` (75 files)
- `drawer` (27 files)
- `look-and-feel/org.tomo.dark` (1 files)
- `look-and-feel/org.tomo.light` (1 files)
- `wallpapers/TomoFujiSakuraDay` (3 files)
- `wallpapers/TomoFujiSakuraNight` (3 files)

## Things that were never in your tar and came from elsewhere

- `themes/drawer/` - Tomo Drawer 0.5.1 (your supplied zip, unchanged)
- `themes/branding/` - logo pack (from the earlier release; identical to the original logo files)
- `tools/generators/` - icon / colour / Plymouth / Konsole generator scripts (from the earlier release)

## About image quality

The 5120x2880 and 7680x4320 versions of the Kokoro wallpapers and the 2048 px logo files were already present in your files; they are enlarged copies of the 4K / 1024 px originals. Enlarging cannot add real detail, but nothing was degraded - the originals are untouched and included.
