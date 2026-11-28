#!/usr/bin/env python3
"""Brand assets: logo (enso ring + sun), wordmark, lockups. Text is converted to outlines (no font dependency)."""
import math, os, io
from fontTools.ttLib import TTFont, TTCollection
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
import resvg_py

INTER = "/usr/share/fonts/opentype/inter/Inter-SemiBold.otf"
INTER_L = "/usr/share/fonts/opentype/inter/Inter-Light.otf"
NOTO = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"

SAKURA, FUJI, ASAGI, KINCHA, DAIDAI = "#F4A6BA", "#8E96E6", "#6FC3DA", "#F6D07E", "#EE9A5A"


def _font(path, num=0):
    if path.endswith(".ttc"):
        return TTCollection(path).fonts[num]
    return TTFont(path)


def text_path(fontpath, text, size, tracking=0.0, num=0):
    f = _font(fontpath, num)
    gs = f.getGlyphSet(); cmap = f.getBestCmap(); upm = f["head"].unitsPerEm
    sc = size / upm; x = 0.0; ds = []
    for ch in text:
        gn = cmap.get(ord(ch))
        if gn is None:
            x += size * 0.3; continue
        pen = SVGPathPen(gs)
        gs[gn].draw(TransformPen(pen, (sc, 0, 0, -sc, x, 0)))
        d = pen.getCommands()
        if d: ds.append(d)
        x += gs[gn].width * sc + tracking
    return " ".join(ds), x - tracking


# ---------------- logo mark ----------------
CX = CY = 64
R, SW = 27.0, 10.0
TH0, SWEEP = -32.0, 292.0  # gap at top-right


def pt(r, th):
    t = math.radians(th)
    return CX + r * math.cos(t), CY + r * math.sin(t)


def ring_geometry():
    ro, ri = R + SW / 2, R - SW / 2
    th1 = TH0 + SWEEP
    a0o, a1o, a1i, a0i = pt(ro, TH0), pt(ro, th1), pt(ri, th1), pt(ri, TH0)
    large = 1 if SWEEP > 180 else 0
    d = (f"M{a0o[0]:.2f} {a0o[1]:.2f} A{ro} {ro} 0 {large} 1 {a1o[0]:.2f} {a1o[1]:.2f} "
         f"L{a1i[0]:.2f} {a1i[1]:.2f} A{ri} {ri} 0 {large} 0 {a0i[0]:.2f} {a0i[1]:.2f} Z")
    caps = [pt(R, TH0), pt(R, th1)]
    return d, caps


def mark_glyph(uid="m", mono=None, dot_off=(0, 0)):
    """Returns (defs, body) for the flat mark centred at 64,64."""
    d, caps = ring_geometry()
    if mono:
        fill = mono; dotfill = mono
        defs = ""
    else:
        fill = f"url(#ring{uid})"; dotfill = f"url(#sun{uid})"
        defs = (f'<linearGradient id="ring{uid}" gradientUnits="userSpaceOnUse" x1="36" y1="34" x2="92" y2="94">'
                f'<stop offset="0" stop-color="{SAKURA}"/><stop offset=".55" stop-color="{FUJI}"/><stop offset="1" stop-color="{ASAGI}"/></linearGradient>'
                f'<linearGradient id="sun{uid}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{KINCHA}"/><stop offset="1" stop-color="{DAIDAI}"/></linearGradient>')
    body = (f'<path d="{d}" fill="{fill}"/>' + "".join(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{SW / 2}" fill="{fill}"/>' for x, y in caps) +
            f'<circle cx="{CX + dot_off[0]}" cy="{CY + dot_off[1]}" r="8.5" fill="{dotfill}"/>')
    return defs, body


def svg_wrap(defs, body, w=128, h=128, vb=None):
    vb = vb or f"0 0 {w} {h}"
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{vb}"><defs>{defs}</defs>{body}</svg>\n'


def logo_flat():
    defs, body = mark_glyph()
    return svg_wrap(defs, body, vb="22 22 84 84", w=512, h=512)


def logo_symbolic(fill="#2e3436"):
    _, body = mark_glyph(mono=fill)
    return svg_wrap("", body, 16, 16, "22 22 84 84")


def logo_tile(T):
    import build_icons as B
    defs, body = mark_glyph("t")
    glyph = f"<defs>{defs}</defs>{body}"
    return B.svg_tile(T, "pale", None, glyph, 9000)


def wordmark(name, kanji, fg, fg2, size=64, with_kanji=True):
    """Return (svg_body, width, height) for stacked wordmark centered around x=0 baseline layout."""
    with_kanji = with_kanji and bool(kanji)
    d1, w1 = text_path(INTER, name.lower(), size, tracking=size * 0.10)
    parts = [(d1, w1, size, fg)]
    h = size * 1.05
    if with_kanji:
        d2, w2 = text_path(NOTO, kanji, size * 0.42, tracking=size * 0.10, num=0)
        parts.append((d2, w2, size * 0.42, fg2))
        h += size * 0.62
    W = max(p[1] for p in parts)
    body = f'<g transform="translate({(W - w1) / 2:.2f} {size * 0.80:.2f})"><path d="{d1}" fill="{fg}"/></g>'
    if with_kanji:
        body += f'<g transform="translate({(W - w2) / 2:.2f} {size * 0.80 + size * 0.62:.2f})"><path d="{d2}" fill="{fg2}"/></g>'
    return body, W, h


def wordmark_svg(name, kanji, fg, fg2, size=64, with_kanji=True, pad=8):
    body, W, h = wordmark(name, kanji, fg, fg2, size, with_kanji)
    return svg_wrap("", f'<g transform="translate({pad} {pad})">{body}</g>', int(W + 2 * pad), int(h + 2 * pad))


def lockup_h(name, kanji, fg, fg2):
    defs, mk = mark_glyph("h")
    body, W, h = wordmark(name, kanji, fg, fg2, 54, True)
    s = 1.0
    full_w = 84 + 18 + W
    inner = (f'<g transform="translate(-22 -22)">{mk}</g>' +
             f'<g transform="translate({84 + 18} {(84 - h) / 2 + 4:.2f})">{body}</g>')
    return svg_wrap(defs, f'<g transform="translate(10 10)">{inner}</g>', int(full_w + 20), 104)


def lockup_v(name, kanji, fg, fg2, size=60):
    defs, mk = mark_glyph("v")
    body, W, h = wordmark(name, kanji, fg, fg2, size, True)
    width = max(W, 84) + 40
    inner = (f'<g transform="translate({(width - 84) / 2 - 22 + 0:.2f} {-22 + 14})">{mk}</g>' +
             f'<g transform="translate({(width - W) / 2:.2f} {84 + 34})">{body}</g>')
    return svg_wrap(defs, inner, int(width), int(84 + 34 + h + 20))


def png(svg, path, w=None, h=None):
    kw = {}
    if w: kw["width"] = w
    if h: kw["height"] = h
    open(path, "wb").write(bytes(resvg_py.svg_to_bytes(svg_string=svg, **kw)))


def build_brand(out, name, kanji, meaning_en):
    import build_icons as B
    d = os.path.join(out, "Branding")
    os.makedirs(d, exist_ok=True)
    n = name.lower()
    fg_l, fg2_l = "#56617D", "#8E99B5"
    fg_d, fg2_d = "#E3E8F7", "#9AA6C6"
    files = {
        f"{n}-logo.svg": logo_flat(),
        f"{n}-logo-symbolic.svg": logo_symbolic(),
        f"{n}-logo-tile-light.svg": logo_tile(B.LIGHT),
        f"{n}-logo-tile-dark.svg": logo_tile(B.DARK),
        f"{n}-wordmark-for-light-bg.svg": wordmark_svg(name, kanji, fg_l, fg2_l),
        f"{n}-wordmark-for-dark-bg.svg": wordmark_svg(name, kanji, fg_d, fg2_d),
        f"{n}-lockup-horizontal-for-light-bg.svg": lockup_h(name, kanji, fg_l, fg2_l),
        f"{n}-lockup-horizontal-for-dark-bg.svg": lockup_h(name, kanji, fg_d, fg2_d),
        f"{n}-lockup-vertical-for-light-bg.svg": lockup_v(name, kanji, fg_l, fg2_l),
        f"{n}-lockup-vertical-for-dark-bg.svg": lockup_v(name, kanji, fg_d, fg2_d),
    }
    for fn, s in files.items():
        open(os.path.join(d, fn), "w").write(s)
    for sz in (512, 256, 128, 64, 48, 32):
        png(files[f"{n}-logo.svg"], os.path.join(d, f"{n}-logo-{sz}.png"), sz, sz)
        png(files[f"{n}-logo-tile-light.svg"], os.path.join(d, f"{n}-logo-tile-light-{sz}.png"), sz, sz)
        png(files[f"{n}-logo-tile-dark.svg"], os.path.join(d, f"{n}-logo-tile-dark-{sz}.png"), sz, sz)
    png(files[f"{n}-lockup-horizontal-for-light-bg.svg"], os.path.join(d, f"{n}-lockup-horizontal-light.png"), zoom=None, w=1200) if False else None
    # large previews on backgrounds
    from PIL import Image
    def sheet(bgc, tile, lock, path):
        im = Image.new("RGB", (1600, 640), bgc)
        t = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=tile, width=360, height=360)))).convert("RGBA")
        im.paste(t, (70, 140), t)
        l = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=lock, zoom=2.2)))).convert("RGBA")
        im.paste(l, (520, (640 - l.size[1]) // 2), l)
        im.save(path)
    sheet("#E6EBF4", files[f"{n}-logo-tile-light.svg"], files[f"{n}-lockup-horizontal-for-light-bg.svg"], os.path.join(d, "PREVIEW-logo-light.png"))
    sheet("#232836", files[f"{n}-logo-tile-dark.svg"], files[f"{n}-lockup-horizontal-for-dark-bg.svg"], os.path.join(d, "PREVIEW-logo-dark.png"))
    open(os.path.join(d, "os-release.example"), "w").write(
        f'''# Put this in /etc/os-release (and /usr/lib/os-release) of your OS image.
NAME="{name} OS"
PRETTY_NAME="{name} OS{(' (' + kanji + ')') if kanji else ''}"
ID={n}
ID_LIKE=debian
VERSION_ID="0.1"
VERSION="0.1 (alpha)"
HOME_URL="https://example.com/{n}"
LOGO={n}-logo
{('# Meaning: ' + name + ' = ' + meaning_en) if meaning_en else ''}
''')
    return files


if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.dirname(__file__))
    build_brand(sys.argv[1] if len(sys.argv) > 1 else "out", "Nagomi", "和み", "calm, soothing harmony")
    print("brand done")
