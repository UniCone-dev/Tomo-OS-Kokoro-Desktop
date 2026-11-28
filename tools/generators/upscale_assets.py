#!/usr/bin/env python3
# Upscale/enhance the raster assets of the package (Lanczos + gentle sharpening, 5K/8K wallpapers, 2x logos).
# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev> - MIT License
"""Stage 3: enhance / upscale raster assets and tidy SVG icons. Originals of replaced files go to archive/."""
import os, sys, glob, shutil, subprocess
import numpy as np, cv2
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
def O(*p): return os.path.join(OUT, *p)
ORIG = O("archive/originals-before-upscale")

def keep_original(path):
    rel = os.path.relpath(path, OUT)
    dst = os.path.join(ORIG, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if not os.path.exists(dst):
        shutil.copy2(path, dst)

def lanczos_rgba(im, scale, sharpen=0.5):
    """Premultiplied-alpha Lanczos upscale + gentle unsharp on colour only (alpha edge kept clean)."""
    im = im.convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb, al = a[..., :3] * a[..., 3:4], a[..., 3]
    h, w = al.shape
    nw, nh = int(round(w * scale)), int(round(h * scale))
    rgb2 = cv2.resize(rgb, (nw, nh), interpolation=cv2.INTER_LANCZOS4)
    al2 = np.clip(cv2.resize(al, (nw, nh), interpolation=cv2.INTER_LANCZOS4), 0, 1)
    if sharpen > 0:
        blur = cv2.GaussianBlur(rgb2, (0, 0), 1.0 * scale / 2 + 0.4)
        rgb2 = np.clip(rgb2 + (rgb2 - blur) * sharpen, 0, 1)
    rgb2 = np.minimum(rgb2, al2[..., None])
    out = np.zeros((nh, nw, 4), np.float32)
    nz = al2 > 1e-4
    out[..., :3][nz] = rgb2[nz] / al2[nz][:, None]
    out[..., 3] = al2
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")

def lanczos_rgb(im, nw, nh, sharpen=0.35, noise=0.0):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r = cv2.resize(a, (nw, nh), interpolation=cv2.INTER_LANCZOS4)
    if sharpen > 0:
        blur = cv2.GaussianBlur(r, (0, 0), 1.1)
        r = r + (r - blur) * sharpen
    if noise > 0:  # dither: hides banding in smooth pastel gradients after upscaling
        rng = np.random.default_rng(7)
        r = r + rng.normal(0, noise, r.shape[:2])[..., None]
    return Image.fromarray(np.clip(r + 0.5, 0, 255).astype(np.uint8), "RGB")

report = []

# 1) Branding logos: add 1024 and 2048 px companions (originals untouched)
for p in sorted(glob.glob(O("components/branding/*/*-512.png"))):
    base = p[:-8]
    src = Image.open(p)
    for size in (1024, 2048):
        lanczos_rgba(src, size / 512.0, sharpen=0.55).save("%s-%d.png" % (base, size), optimize=False)
        report.append(("new", os.path.relpath("%s-%d.png" % (base, size), OUT)))

# 2) Splash / SDDM / source images: QML draws them at a fixed size, so a 2x file is drop-in and crisper on HiDPI
fixed = (glob.glob(O("components/sddm/tomo-kokoro/images/*.png")) +
         glob.glob(O("components/look-and-feel/*/contents/splash/images/logo.png")) +
         glob.glob(O("components/look-and-feel/*/contents/splash/images/wordmark.png")) +
         glob.glob(O("source/qml/images/*.png")))
for p in sorted(fixed):
    keep_original(p)
    lanczos_rgba(Image.open(p), 2.0, sharpen=0.5).save(p)
    report.append(("2x", os.path.relpath(p, OUT)))

# 3) Preview screenshots -> 1920x1080 (System Settings thumbnails / docs)
prev = (glob.glob(O("components/look-and-feel/*/contents/previews/*.png")) +
        [O("components/sddm/tomo-kokoro/preview.png"), O("components/wallpaper-plugin/org.kokoro.dynamic/contents/previews/preview.png")] +
        [p for p in glob.glob(O("docs/previews/*.png")) if Image.open(p).size == (1280, 720)])
for p in sorted(set(prev)):
    keep_original(p)
    lanczos_rgb(Image.open(p), 1920, 1080, sharpen=0.4).save(p, optimize=True)
    report.append(("1080p", os.path.relpath(p, OUT)))

# 4) Wallpapers: add 5K and 8K versions next to the 4K files (Plasma picks the closest size for the screen)
for d in glob.glob(O("components/wallpapers/*/contents/images*")):
    src = os.path.join(d, "3840x2160.jpg")
    if not os.path.exists(src):
        continue
    im = Image.open(src)
    for (w, h) in ((5120, 2880), (7680, 4320)):
        lanczos_rgb(im, w, h, sharpen=0.30, noise=0.55).save(os.path.join(d, "%dx%d.jpg" % (w, h)), quality=93, subsampling=0)
        report.append(("new", os.path.relpath(os.path.join(d, "%dx%d.jpg" % (w, h)), OUT)))

# 5) SVG icons: validate and add precise-geometry hints to the root element (content is not minified or altered)
bad, touched = [], 0
for p in glob.glob(O("components/icons/*/scalable/*/*.svg")) + glob.glob(O("components/branding/*/*.svg")):
    r = subprocess.run(["xmllint", "--noout", p], capture_output=True, text=True)
    if r.returncode != 0:
        bad.append(p); continue
    s = open(p, encoding="utf-8").read()
    if 'shape-rendering=' not in s.split(">", 1)[0] and s.lstrip().startswith("<svg"):
        s = s.replace("<svg ", '<svg shape-rendering="geometricPrecision" text-rendering="geometricPrecision" ', 1)
        open(p, "w", encoding="utf-8").write(s); touched += 1
print("svg touched", touched, "invalid", len(bad))
for b in bad: print("INVALID SVG", b)

# icon themes: widen the size range so the same SVGs are used from tiny to 8K-class HiDPI
for t in ("Kokoro", "Kokoro-Dark"):
    p = O("components/icons", t, "index.theme")
    s = open(p).read().replace("MaxSize=512", "MaxSize=1024")
    open(p, "w").write(s)

open(O("docs/upscale-report.txt"), "w").write("\n".join("%-6s %s" % r for r in report) + "\n")
print(len(report), "raster files produced/updated;", "originals kept in archive/originals-before-upscale")
