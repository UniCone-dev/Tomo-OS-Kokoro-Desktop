#!/usr/bin/env python3
"""Wallpapers (3840x2160) for the OS: neumorphic light/dark, pastel dawn, dusk, seigaiha waves."""
import os, math, io
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import resvg_py

W, H = 3840, 2160
SAKURA, FUJI, ASAGI = (244, 166, 186), (142, 150, 230), (111, 195, 218)


def hx(c): c = c.lstrip("#"); return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float)


def diag_gradient(w, h, stops, angle=35):
    """stops: [(pos, '#hex'), ...]"""
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    a = math.radians(angle)
    t = (xx * math.cos(a) + yy * math.sin(a))
    t = (t - t.min()) / (t.max() - t.min())
    out = np.zeros((h, w, 3))
    pos = [s[0] for s in stops]; cols = [hx(s[1]) for s in stops]
    for ch in range(3):
        out[..., ch] = np.interp(t, pos, [c[ch] for c in cols])
    return out


def blur_small(mask, radius, scale=4):
    w, h = mask.size
    m = mask.resize((w // scale, h // scale), Image.BILINEAR).filter(ImageFilter.GaussianBlur(radius / scale))
    return m.resize((w, h), Image.BICUBIC)


def shape_mask(size, kind, box, r):
    ss = 2
    x0, y0, x1, y1 = box
    pad = 4
    bw, bh = (x1 - x0) + 2 * pad, (y1 - y0) + 2 * pad
    m = Image.new("L", (bw * ss, bh * ss), 0)
    d = ImageDraw.Draw(m)
    b = (pad * ss, pad * ss, (bw - pad) * ss - 1, (bh - pad) * ss - 1)
    if kind == "rr": d.rounded_rectangle(b, r * ss, fill=255)
    else: d.ellipse(b, fill=255)
    m = m.resize((bw, bh), Image.LANCZOS)
    full = Image.new("L", size, 0)
    full.paste(m, (x0 - pad, y0 - pad))
    return full


def neumorph(dark, shapes):
    base = hx("#E6EBF4") if not dark else hx("#232836")
    img = np.ones((H, W, 3)) * base
    g = diag_gradient(W, H, [(0, "#EEF2FA"), (1, "#D9E0EE")] if not dark else [(0, "#2B3144"), (1, "#1B1F2B")], 40)
    img = g
    hi = hx("#FFFFFF") if not dark else hx("#3F4863")
    lo = hx("#A9B5CE") if not dark else hx("#090B11")
    off = 38
    for (kind, box, r, depth) in shapes:
        m = shape_mask((W, H), kind, box, r)
        sign = 1 if depth > 0 else -1
        hl = blur_small(Image.fromarray(np.roll(np.roll(np.array(m), -off, 0), -off, 1)), 70)
        sh = blur_small(Image.fromarray(np.roll(np.roll(np.array(m), off, 0), off, 1)), 90)
        hla = np.array(hl, float)[..., None] / 255 * (0.95 if not dark else 0.8)
        sha = np.array(sh, float)[..., None] / 255 * (0.62 if not dark else 0.85)
        img = img * (1 - sha) + lo * sha
        img = img * (1 - hla) + hi * hla
        # body fill (crisp)
        x0, y0, x1, y1 = box
        mm = np.array(m, float)[..., None] / 255
        yy = np.linspace(0, 1, H)[:, None, None]
        c1, c2 = (hx("#F0F3FB"), hx("#DDE4F1")) if not dark else (hx("#313852"), hx("#232938"))
        body = c1 * (1 - yy) + c2 * yy
        img = img * (1 - mm) + body * mm
    return img


def ring_layer(cx, cy, r, w, th0, sweep, colors, alpha=1.0, blur=0):
    ss = 1
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    box = (cx - r, cy - r, cx + r, cy + r)
    d.arc(box, th0, th0 + sweep, fill=255, width=w)
    for ang in (th0, th0 + sweep):
        px, py = cx + (r - w / 2) * math.cos(math.radians(ang)), cy + (r - w / 2) * math.sin(math.radians(ang))
        d.ellipse((px - w / 2, py - w / 2, px + w / 2, py + w / 2), fill=255)
    if blur: m = m.filter(ImageFilter.GaussianBlur(blur))
    bw = int(2 * r + w)
    lg = diag_gradient(bw, bw, [(0, "#%02X%02X%02X" % colors[0]), (.55, "#%02X%02X%02X" % colors[1]), (1, "#%02X%02X%02X" % colors[2])], 40)
    grad = np.zeros((H, W, 3))
    x0, y0 = int(cx - bw / 2), int(cy - bw / 2)
    grad[y0:y0 + bw, x0:x0 + bw] = lg
    return grad, np.array(m, float)[..., None] / 255 * alpha


def blobs(img, items, scale=4):
    """items: (cx, cy, r, (r,g,b), alpha)"""
    h, w = H // scale, W // scale
    for (cx, cy, r, col, a) in items:
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).ellipse(((cx - r) / scale, (cy - r) / scale, (cx + r) / scale, (cy + r) / scale), fill=255)
        m = m.filter(ImageFilter.GaussianBlur(r / scale * 0.55)).resize((W, H), Image.BICUBIC)
        mm = np.array(m, float)[..., None] / 255 * a
        img = img * (1 - mm) + np.array(col, float) * mm
    return img


def save(arr, path):
    Image.fromarray(np.clip(arr, 0, 255).astype("uint8")).save(path, quality=93, subsampling=0)


def make_neumorph(dark, path):
    sh = [("rr", (330, 230, 1330, 1000), 210, 1), ("rr", (1900, 380, 3450, 1560), 300, 1),
          ("rr", (760, 1180, 1950, 1920), 190, 1), ("rr", (2500, 1500, 3250, 1960), 170, 1)]
    img = neumorph(dark, sh)
    # concave dish + brand ring (enso) on the big card
    cx, cy = 2675, 970
    dish = shape_mask((W, H), "ell", (cx - 360, cy - 360, cx + 360, cy + 360), 0)
    hi = hx("#FFFFFF") if not dark else hx("#3F4863"); lo = hx("#A9B5CE") if not dark else hx("#090B11")
    inner_sh = blur_small(Image.fromarray(255 - np.roll(np.roll(np.array(dish), 20, 0), 20, 1)), 36)
    mm = np.array(dish, float)[..., None] / 255
    ish = (np.array(inner_sh, float)[..., None] / 255) * mm
    img = img * (1 - ish * .35) + lo * ish * .35
    base = hx("#E3E9F3") if not dark else hx("#202534")
    img = img * (1 - mm * .5) + base * mm * .5
    grad, rm = ring_layer(cx, cy, 250, 52, -32, 292, [SAKURA, FUJI, ASAGI], 0.95 if not dark else 0.9)
    img = img * (1 - rm) + grad * rm
    sun = shape_mask((W, H), "ell", (cx - 52, cy - 52, cx + 52, cy + 52), 0)
    sm = np.array(sun, float)[..., None] / 255
    img = img * (1 - sm) + np.array((246, 208, 126), float) * sm
    save(img, path)


def make_dawn(path):
    img = diag_gradient(W, H, [(0, "#BFE5F4"), (.5, "#D9C9F0"), (1, "#FAC9DE")], 35)
    img = blobs(img, [(700, 500, 700, (255, 255, 255), .45), (3100, 600, 800, (255, 236, 246), .5), (2000, 1750, 900, (190, 222, 250), .35),
                      (3300, 1800, 600, (255, 214, 232), .4), (300, 1800, 600, (200, 232, 248), .4)])
    grad, rm = ring_layer(2750, 1000, 640, 40, -32, 292, [(255, 255, 255), (255, 255, 255), (255, 255, 255)], .42, blur=1.5)
    img = img * (1 - rm) + grad * rm
    grad, rm = ring_layer(2750, 1000, 640, 40, -32, 292, [SAKURA, FUJI, ASAGI], .0)
    save(img, path)


def make_dusk(path):
    img = diag_gradient(W, H, [(0, "#1B1F3B"), (.5, "#35305F"), (1, "#24566C")], 35)
    img = blobs(img, [(800, 450, 800, (244, 166, 186), .22), (3050, 700, 850, (111, 195, 218), .22), (2000, 1900, 900, (142, 150, 230), .28),
                      (3500, 1800, 500, (246, 208, 126), .12)])
    grad, rm = ring_layer(2750, 1000, 640, 34, -32, 292, [SAKURA, FUJI, ASAGI], .55, blur=1.2)
    img = img * (1 - rm) + grad * rm
    rng = np.random.default_rng(7)
    star = Image.new("L", (W, H), 0); d = ImageDraw.Draw(star)
    for _ in range(260):
        x, y = rng.integers(0, W), rng.integers(0, int(H * .7)); r = rng.choice([1, 1, 2, 3])
        d.ellipse((x - r, y - r, x + r, y + r), fill=int(rng.integers(120, 255)))
    sm = np.array(star.filter(ImageFilter.GaussianBlur(.8)), float)[..., None] / 255 * .8
    img = img * (1 - sm) + 255 * sm
    save(img, path)


def make_seigaiha(path):
    cw, ch = 240, 60
    rows = []
    fills = ["#E9F0FA", "#E1EAF6", "#D9E4F3", "#D1DEEF"]
    for j in range(0, H // ch + 4):
        y = j * ch
        for i in range(-1, W // cw + 2):
            x = i * cw + (cw / 2 if j % 2 else 0)
            for k, r in enumerate((120, 96, 72, 48, 24)):
                rows.append(f'<circle cx="{x:.0f}" cy="{y + 120}" r="{r}" fill="{fills[k % 4] if k < 4 else "#F2F6FC"}" stroke="#C3D3E8" stroke-width="3"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>'
           f'<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F4F7FC"/><stop offset="1" stop-color="#DCE6F4"/></linearGradient>'
           f'<linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F7FC" stop-opacity="1"/><stop offset=".55" stop-color="#F4F7FC" stop-opacity=".0"/></linearGradient>'
           f'<linearGradient id="fadeb" x1="0" y1="0" x2="0" y2="1"><stop offset=".7" stop-color="#C8D8EC" stop-opacity="0"/><stop offset="1" stop-color="#C8D8EC" stop-opacity=".55"/></linearGradient>'
           f'</defs><rect width="{W}" height="{H}" fill="url(#bg)"/>' + "".join(rows) +
           f'<rect width="{W}" height="{H}" fill="url(#fade)"/><rect width="{W}" height="{H}" fill="url(#fadeb)"/></svg>')
    open(path, "wb").write(bytes(resvg_py.svg_to_bytes(svg_string=svg)))
    Image.open(path).convert("RGB").save(path.replace(".png", ".jpg") if path.endswith(".png") else path, quality=93)
    if path.endswith(".png"): os.remove(path)


def build(out):
    d = os.path.join(out, "Wallpapers")
    os.makedirs(d, exist_ok=True)
    make_neumorph(False, f"{d}/limeless-light.jpg")
    make_neumorph(True, f"{d}/limeless-dark.jpg")
    make_dawn(f"{d}/limeless-dawn.jpg")
    make_dusk(f"{d}/limeless-dusk.jpg")
    make_seigaiha(f"{d}/limeless-seigaiha.png")
    xmld = os.path.join(d, "gnome-background-properties")
    os.makedirs(xmld, exist_ok=True)
    entries = [("Limeless Light", "light", "dark"), ("Limeless Dawn", "dawn", "dusk"), ("Limeless Seigaiha", "seigaiha", None)]
    x = '<?xml version="1.0"?>\n<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">\n<wallpapers>\n'
    for nm, a, b in entries:
        x += f'  <wallpaper deleted="false">\n    <name>{nm}</name>\n    <filename>/usr/share/backgrounds/limeless/limeless-{a}.jpg</filename>\n'
        if b: x += f'    <filename-dark>/usr/share/backgrounds/limeless/limeless-{b}.jpg</filename-dark>\n'
        x += '    <options>zoom</options>\n    <shade_type>solid</shade_type>\n    <pcolor>#E6EBF4</pcolor>\n    <scolor>#E6EBF4</scolor>\n  </wallpaper>\n'
    x += '  <wallpaper deleted="false">\n    <name>Limeless Dark</name>\n    <filename>/usr/share/backgrounds/limeless/limeless-dark.jpg</filename>\n    <options>zoom</options>\n    <shade_type>solid</shade_type>\n    <pcolor>#232836</pcolor>\n    <scolor>#232836</scolor>\n  </wallpaper>\n</wallpapers>\n'
    open(f"{xmld}/limeless.xml", "w").write(x)
    # thumbnails sheet
    names = ["light", "dark", "dawn", "dusk", "seigaiha"]
    sheet = Image.new("RGB", (3 * 640 + 40, 2 * 360 + 30), "#888")
    for i, n in enumerate(names):
        im = Image.open(f"{d}/limeless-{n}.jpg").resize((640, 360), Image.LANCZOS)
        sheet.paste(im, (10 + (i % 3) * 650, 10 + (i // 3) * 370))
    sheet.save(os.path.join(out, "Preview-Wallpapers.jpg"), quality=90)


if __name__ == "__main__":
    import sys
    build(sys.argv[1] if len(sys.argv) > 1 else "out")
    print("wallpapers done")
