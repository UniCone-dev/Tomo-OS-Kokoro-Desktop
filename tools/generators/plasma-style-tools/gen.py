#!/usr/bin/env python3
"""Generates the Tomo Plasma styles (TomoLight / TomoDark) as plain SVG + colors + metadata.
   python3 tools/gen.py  -> writes ./TomoLight and ./TomoDark (and tools/rects.json for the previewer)"""
import json, os, shutil

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RECTS = {}   # file key -> {element id: (x, y, w, h)}


# ---------------------------------------------------------------- primitives
def rect(x, y, w, h, extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {extra}/>'


def frame_block(prefix, y0, R, bw, fc, fo, bc, bo, rnd=(1, 1, 1, 1), sides=(1, 1, 1, 1),
                margins=(12, 12, 12, 12), rects=None):
    """One 3x3 nine-slice block (3R x 3R) at vertical offset y0.
       rnd   = rounded corners (tl, tr, bl, br)      sides = drawn borders (top, right, bottom, left)
       margins = (left, top, right, bottom) content margins."""
    P = (prefix + "-") if prefix else ""
    st, sr, sb, sl = sides
    tl, tr, bl, br = rnd
    F = f'fill="{fc}" fill-opacity="{fo}"'
    B = f'fill="{bc}" fill-opacity="{bo}"'
    x1, x2, x3 = R, 2 * R, 3 * R
    r0, r1, r2, r3 = y0, y0 + R, y0 + 2 * R, y0 + 3 * R
    out = []

    def add(name, body, x, y, w, h):
        out.append(f'<g id="{P}{name}">{body}</g>')
        rects[f"{P}{name}"] = (x, y, w, h)

    add("center", rect(x1, r1, R, R, F), x1, r1, R, R)
    add("top", rect(x1, r0, R, R, F) + (rect(x1, r0, R, bw, B) if st else ""), x1, r0, R, R)
    add("bottom", rect(x1, r2, R, R, F) + (rect(x1, r3 - bw, R, bw, B) if sb else ""), x1, r2, R, R)
    add("left", rect(0, r1, R, R, F) + (rect(0, r1, bw, R, B) if sl else ""), 0, r1, R, R)
    add("right", rect(x2, r1, R, R, F) + (rect(x3 - bw, r1, bw, R, B) if sr else ""), x2, r1, R, R)

    ri = R - bw
    # top-left
    if tl:
        body = (f'<path d="M {R},{r1} L 0,{r1} A {R},{R} 0 0 1 {R},{r0} Z" {F}/>'
                f'<path d="M 0,{r1} A {R},{R} 0 0 1 {R},{r0} L {R},{r0 + bw} A {ri},{ri} 0 0 0 {bw},{r1} Z" {B}/>')
    else:
        body = rect(0, r0, R, R, F) + (rect(0, r0, R, bw, B) if st else "") + (rect(0, r0, bw, R, B) if sl else "")
    add("topleft", body, 0, r0, R, R)
    # top-right
    if tr:
        body = (f'<path d="M {x2},{r1} L {x2},{r0} A {R},{R} 0 0 1 {x3},{r1} Z" {F}/>'
                f'<path d="M {x2},{r0} A {R},{R} 0 0 1 {x3},{r1} L {x3 - bw},{r1} A {ri},{ri} 0 0 0 {x2},{r0 + bw} Z" {B}/>')
    else:
        body = rect(x2, r0, R, R, F) + (rect(x2, r0, R, bw, B) if st else "") + (rect(x3 - bw, r0, bw, R, B) if sr else "")
    add("topright", body, x2, r0, R, R)
    # bottom-left
    if bl:
        body = (f'<path d="M {R},{r2} L 0,{r2} A {R},{R} 0 0 0 {R},{r3} Z" {F}/>'
                f'<path d="M 0,{r2} A {R},{R} 0 0 0 {R},{r3} L {R},{r3 - bw} A {ri},{ri} 0 0 1 {bw},{r2} Z" {B}/>')
    else:
        body = rect(0, r2, R, R, F) + (rect(0, r3 - bw, R, bw, B) if sb else "") + (rect(0, r2, bw, R, B) if sl else "")
    add("bottomleft", body, 0, r2, R, R)
    # bottom-right
    if br:
        body = (f'<path d="M {x2},{r2} L {x3},{r2} A {R},{R} 0 0 1 {x2},{r3} Z" {F}/>'
                f'<path d="M {x3},{r2} A {R},{R} 0 0 1 {x2},{r3} L {x2},{r3 - bw} A {ri},{ri} 0 0 0 {x3 - bw},{r2} Z" {B}/>')
    else:
        body = rect(x2, r2, R, R, F) + (rect(x2, r3 - bw, R, bw, B) if sb else "") + (rect(x3 - bw, r2, bw, R, B) if sr else "")
    add("bottomright", body, x2, r2, R, R)

    # hints (transparent rectangles, only their size matters)
    hx = 3 * R + 16
    ml, mt, mr, mb = margins
    hint = 'fill="#ff00ff" fill-opacity="0"'
    out.append(f'<g id="{P}hint-left-margin">{rect(hx, y0, ml, 1, hint)}</g>')
    out.append(f'<g id="{P}hint-right-margin">{rect(hx + 40, y0, mr, 1, hint)}</g>')
    out.append(f'<g id="{P}hint-top-margin">{rect(hx + 80, y0, 1, mt, hint)}</g>')
    out.append(f'<g id="{P}hint-bottom-margin">{rect(hx + 90, y0, 1, mb, hint)}</g>')
    out.append(f'<g id="{P}hint-stretch-borders">{rect(hx + 100, y0, 1, 1, hint)}</g>')
    return "\n".join(out), y0 + 3 * R + 8


def shadow_block(y0, rects, col, peak, R=22, D=26):
    """Soft drop shadow (prefix 'shadow-'), strictly OUTSIDE the window shape.
       Tiles reach I=R px under the window so rounded corners never show a gap (the part under the window
       is fully transparent). Corner tiles use circular gradients centred on the corner arc, so the shadow
       follows the real rounded outline. Hint margins (padding) = D on every side."""
    I = int(round(R))
    Wt = D + I                                 # every tile edge length
    M = 48                                     # stretchable middle
    defs, els = [], []
    xs = (0, Wt, Wt + M, Wt + M + Wt)
    ys = (y0, y0 + Wt, y0 + Wt + M, y0 + Wt + M + Wt)
    prof = lambda t: peak * (1 - t) ** 2       # t = 0 at the window edge .. 1 at the outer end
    ramp = 1.5 / Wt

    def edge_grad(id_, x1, y1, x2, y2):
        frac = D / Wt
        st = "".join(f'<stop offset="{frac * k / 4:.4f}" stop-color="{col}" stop-opacity="{prof(1 - k / 4):.3f}"/>'
                     for k in range(5))
        st += f'<stop offset="{frac + ramp:.4f}" stop-color="{col}" stop-opacity="0"/>'
        st += f'<stop offset="1" stop-color="{col}" stop-opacity="0"/>'
        defs.append(f'<linearGradient id="{id_}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{st}</linearGradient>')

    def corner_grad(id_, cx, cy):
        rr = R + D
        r_in = (R - 1.5) / rr
        st = f'<stop offset="0" stop-color="{col}" stop-opacity="0"/><stop offset="{r_in:.4f}" stop-color="{col}" stop-opacity="0"/>'
        for k in range(5):
            t = k / 4
            st += f'<stop offset="{(R + D * t) / rr:.4f}" stop-color="{col}" stop-opacity="{prof(t):.3f}"/>'
        st += f'<stop offset="1" stop-color="{col}" stop-opacity="0"/>'
        defs.append(f'<radialGradient id="{id_}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{rr}">{st}</radialGradient>')

    def add(name, body, x, y, w, h):
        els.append(f'<g id="shadow-{name}">{body}</g>')
        rects[f"shadow-{name}"] = (x, y, w, h)

    edge_grad("sgTop", 0, 0, 0, 1); edge_grad("sgBottom", 0, 1, 0, 0)
    edge_grad("sgLeft", 0, 0, 1, 0); edge_grad("sgRight", 1, 0, 0, 0)
    corner_grad("sgTL", xs[1], ys[1])          # centre = the tile's bottom-right corner (= arc centre)
    corner_grad("sgTR", xs[2], ys[1])
    corner_grad("sgBL", xs[1], ys[2])
    corner_grad("sgBR", xs[2], ys[2])

    add("topleft", rect(xs[0], ys[0], Wt, Wt, 'fill="url(#sgTL)"'), xs[0], ys[0], Wt, Wt)
    add("top", rect(xs[1], ys[0], M, Wt, 'fill="url(#sgTop)"'), xs[1], ys[0], M, Wt)
    add("topright", rect(xs[2], ys[0], Wt, Wt, 'fill="url(#sgTR)"'), xs[2], ys[0], Wt, Wt)
    add("left", rect(xs[0], ys[1], Wt, M, 'fill="url(#sgLeft)"'), xs[0], ys[1], Wt, M)
    add("right", rect(xs[2], ys[1], Wt, M, 'fill="url(#sgRight)"'), xs[2], ys[1], Wt, M)
    add("bottomleft", rect(xs[0], ys[2], Wt, Wt, 'fill="url(#sgBL)"'), xs[0], ys[2], Wt, Wt)
    add("bottom", rect(xs[1], ys[2], M, Wt, 'fill="url(#sgBottom)"'), xs[1], ys[2], M, Wt)
    add("bottomright", rect(xs[2], ys[2], Wt, Wt, 'fill="url(#sgBR)"'), xs[2], ys[2], Wt, Wt)
    rects["shadow-meta"] = (D, D, D, I)

    hx = xs[3] + 16
    hint = 'fill="#ff00ff" fill-opacity="0"'
    els.append(f'<g id="shadow-hint-left-margin">{rect(hx, y0, D, 1, hint)}</g>')
    els.append(f'<g id="shadow-hint-right-margin">{rect(hx + 40, y0, D, 1, hint)}</g>')
    els.append(f'<g id="shadow-hint-top-margin">{rect(hx + 80, y0, 1, D, hint)}</g>')
    els.append(f'<g id="shadow-hint-bottom-margin">{rect(hx + 90, y0, 1, D, hint)}</g>')
    els.append(f'<g id="shadow-hint-stretch-borders">{rect(hx + 100, y0, 1, 1, hint)}</g>')
    return "<defs>" + "".join(defs) + "</defs>\n" + "\n".join(els), ys[3] + 8


def svg_doc(body, height, width=520):
    return (f'<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{int(height)}" '
            f'viewBox="0 0 {width} {int(height)}">\n{body}\n</svg>\n')


def write(root, rel, text):
    p = os.path.join(root, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(text)


# ---------------------------------------------------------------- palettes
PAL = {
    "light": dict(
        accent="#4fa3ea", text="#3e3a4a", shadow="#4b4560", shadow_peak=0.24,
        panel=("#f8f6f8", 0.90, "#ffffff", 0.95), panel_opaque=("#f8f6f8", 1.0, "#ffffff", 1.0),
        dialog=("#f8f6f7", 0.97, "#ffffff", 1.0), dialog_opaque=("#f8f6f7", 1.0, "#ffffff", 1.0),
        widget=("#f8f6f7", 0.94, "#ffffff", 0.95), widget_opaque=("#f8f6f7", 1.0, "#ffffff", 1.0),
        widget_glass=("#ffffff", 0.50, "#ffffff", 0.75),
        tooltip=("#fbf9fa", 0.98, "#e4e0e6", 1.0),
        hover=("#ffffff", 0.70, "#ffffff", 0.95), focus=("#ffffff", 0.92, "#4fa3ea", 0.95),
        attn=("#ffdfe3", 0.90, "#ef5a5f", 0.9),
    ),
    "dark": dict(
        accent="#8fa8ff", text="#f6ecff", shadow="#000000", shadow_peak=0.50,
        panel=("#241e3a", 0.74, "#ffffff", 0.16), panel_opaque=("#231d38", 1.0, "#ffffff", 0.14),
        dialog=("#2a2140", 0.95, "#ffffff", 0.14), dialog_opaque=("#2a2140", 1.0, "#ffffff", 0.14),
        widget=("#2a2140", 0.88, "#ffffff", 0.14), widget_opaque=("#2a2140", 1.0, "#ffffff", 0.14),
        widget_glass=("#2a2140", 0.50, "#ffffff", 0.20),
        tooltip=("#31275a", 0.97, "#ffffff", 0.20),
        hover=("#ffffff", 0.14, "#ffffff", 0.30), focus=("#ffffff", 0.22, "#8fa8ff", 0.95),
        attn=("#5a2a40", 0.85, "#ff7a85", 0.9),
    ),
}


def simple_frame_svg(key, spec, R, bw, margins, with_shadow, pal, rects_all):
    rects = {}
    body, y = frame_block("", 0, R, bw, spec[0], spec[1], spec[2], spec[3], margins=margins, rects=rects)
    if with_shadow:
        sh, y = shadow_block(y + 4, rects, pal["shadow"], pal["shadow_peak"], R=R)
        body += "\n" + sh
    rects_all[key] = rects
    return svg_doc(body, y)


def panel_svg(spec, pal, rects_all, key):
    rects = {}
    R, bw = 24, 2          # panel needs to be >= 2*R = 48 px thick
    m = (16, 8, 16, 8)
    blocks = []
    y = 0
    # plain, floating and the four edge prefixes all use the same fully rounded dock shape
    for pfx in ("", "floating", "north", "south", "west", "east"):
        b, y = frame_block(pfx, y, R, bw, spec[0], spec[1], spec[2], spec[3], margins=m, rects=rects)
        blocks.append(b)
    rects_all[key] = rects
    return svg_doc("\n".join(blocks), y)


def states_svg(states, R, bw, margins, rects_all, key):
    rects = {}
    y = 0
    blocks = []
    for name, spec in states:
        b, y = frame_block(name, y, R, bw, spec[0], spec[1], spec[2], spec[3], margins=margins, rects=rects)
        blocks.append(b)
    rects_all[key] = rects
    return svg_doc("\n".join(blocks), y)


def colors_file(mode):
    L = mode == "light"
    if L:
        win_bg, win_alt, fg = "248,246,247", "241,238,240", "62,58,74"
        view_bg, view_alt = "255,255,255", "249,247,248"
        btn_bg, btn_alt = "240,237,240", "232,228,233"
        tip_bg, tip_fg = "251,249,250", "62,58,74"
        accent, hover = "79,163,234", "108,200,185"
        inactive, link, visited = "140,134,152", "79,163,234", "154,134,236"
        sel_bg, sel_fg = "79,163,234", "255,255,255"
    else:
        win_bg, win_alt, fg = "36,30,58", "44,36,68", "246,236,255"
        view_bg, view_alt = "30,25,50", "38,31,60"
        btn_bg, btn_alt = "52,43,80", "60,50,92"
        tip_bg, tip_fg = "49,39,90", "246,236,255"
        accent, hover = "143,168,255", "154,134,236"
        inactive, link, visited = "160,148,184", "143,168,255", "186,156,255"
        sel_bg, sel_fg = "143,168,255", "28,22,50"
    pos, neg, neu = "76,175,120", "239,90,95", "247,201,72"
    act = "244,143,184"

    def grp(name, bg, alt, fgn, dec_focus=accent, dec_hover=hover):
        return (f"[Colors:{name}]\nBackgroundAlternate={alt}\nBackgroundNormal={bg}\nDecorationFocus={dec_focus}\n"
                f"DecorationHover={dec_hover}\nForegroundActive={act}\nForegroundInactive={inactive}\n"
                f"ForegroundLink={link}\nForegroundNegative={neg}\nForegroundNeutral={neu}\nForegroundNormal={fgn}\n"
                f"ForegroundPositive={pos}\nForegroundVisited={visited}\n")

    txt = []
    txt.append("[ColorEffects:Disabled]\nColor=112,111,110\nColorAmount=0\nColorEffect=0\nContrastAmount=0.65\n"
               "ContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n")
    txt.append("[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=112,111,110\nColorAmount=0.025\n"
               "ColorEffect=2\nContrastAmount=0.1\nContrastEffect=2\nEnable=false\nIntensityAmount=0\nIntensityEffect=0\n")
    txt.append(grp("Button", btn_bg, btn_alt, fg))
    txt.append(grp("Complementary", win_bg, win_alt, fg))     # panels may ask for this set: keep it = Window
    txt.append(grp("Header", win_bg, win_alt, fg))
    txt.append(grp("Selection", sel_bg, sel_bg, sel_fg, dec_focus=accent, dec_hover=hover).replace(
        f"ForegroundActive={act}", f"ForegroundActive={sel_fg}").replace(
        f"ForegroundInactive={inactive}", f"ForegroundInactive={sel_fg}").replace(
        f"ForegroundLink={link}", f"ForegroundLink={sel_fg}").replace(
        f"ForegroundVisited={visited}", f"ForegroundVisited={sel_fg}"))
    txt.append(grp("Tooltip", tip_bg, tip_bg, tip_fg))
    txt.append(grp("View", view_bg, view_alt, fg))
    txt.append(grp("Window", win_bg, win_alt, fg))
    txt.append(f"[General]\nColorScheme=Tomo{'Light' if L else 'Dark'}\nName=Tomo {'Light' if L else 'Dark'}\nshadeSortColumn=true\n")
    txt.append("[KDE]\ncontrast=4\n")
    return "\n".join(txt)


def build(mode):
    pal = PAL[mode]
    name = "TomoLight" if mode == "light" else "TomoDark"
    root = os.path.join(OUT, name)
    shutil.rmtree(root, ignore_errors=True)
    rects_all = {}

    def variants(rel, make):
        """rel like 'widgets/panel-background'; make(kind)->svg text for kind in default|opaque"""
        write(root, rel + ".svg", make("default", rel))
        for sub, kind in (("translucent", "default"), ("opaque", "opaque"), ("solid", "opaque")):
            write(root, f"{sub}/{rel}.svg", make(kind, f"{sub}/{rel}"))

    # panel
    variants("widgets/panel-background", lambda k, key: panel_svg(pal["panel_opaque" if k == "opaque" else "panel"], pal, rects_all, key))
    # dialogs / popups (with window shadow)
    variants("dialogs/background", lambda k, key: simple_frame_svg(
        key, pal["dialog_opaque" if k == "opaque" else "dialog"], 30, 2, (18, 18, 18, 18), True, pal, rects_all))
    # desktop widgets
    variants("widgets/background", lambda k, key: simple_frame_svg(
        key, pal["widget_opaque" if k == "opaque" else "widget"], 26, 2, (16, 16, 16, 16), True, pal, rects_all))
    write(root, "widgets/translucentbackground.svg", simple_frame_svg(
        "widgets/translucentbackground", pal["widget_glass"], 26, 2, (16, 16, 16, 16), False, pal, rects_all))
    # tooltip
    variants("widgets/tooltip", lambda k, key: simple_frame_svg(
        key, pal["tooltip"], 16, 1.5, (10, 7, 10, 7), True, pal, rects_all))

    clear = ("#ffffff", 0.0, "#ffffff", 0.0)
    acc = pal["accent"]
    # task manager buttons
    tasks = [
        ("normal", clear), ("minimized", clear),
        ("hover", pal["hover"]), ("pressed", (pal["focus"][0], min(1, pal["focus"][1] + 0.05), pal["focus"][2], pal["focus"][3])),
        ("focus", pal["focus"]), ("attention", pal["attn"]),
    ]
    write(root, "widgets/tasks.svg", states_svg(tasks, 18, 2, (6, 6, 6, 6), rects_all, "widgets/tasks"))
    # list / grid items
    def acc_spec(fo, bo):
        return (acc, fo, acc, bo)
    view = [
        ("normal", clear), ("focus", clear),
        ("hover", acc_spec(0.12, 0.35)), ("pressed", acc_spec(0.26, 0.6)),
        ("selected", acc_spec(0.22, 0.6)), ("selected+hover", acc_spec(0.30, 0.7)),
    ]
    write(root, "widgets/viewitem.svg", states_svg(view, 14, 1.5, (8, 4, 8, 4), rects_all, "widgets/viewitem"))

    # colours + metadata
    write(root, "colors", colors_file(mode))
    meta = {
        "KPlugin": {
            "Authors": [{"Name": "UniCone-dev"}],
            "Description": f"Tomo OS Plasma style ({mode}): soft pastel glass, big round corners",
            "Id": name, "License": "MIT", "Name": f"Tomo {mode.capitalize()}",
            "Version": "0.2", "Website": "",
        },
        "KPackageStructure": "Plasma/Theme",
    }
    write(root, "metadata.json", json.dumps(meta, indent=4, ensure_ascii=False) + "\n")
    write(root, "metadata.desktop",
          f"[Desktop Entry]\nName=Tomo {mode.capitalize()}\nComment={meta['KPlugin']['Description']}\n"
          f"X-KDE-PluginInfo-Author=UniCone-dev\nX-KDE-PluginInfo-Name={name}\nX-KDE-PluginInfo-Version=0.1\n"
          f"X-KDE-PluginInfo-License=MIT\nX-KDE-PluginInfo-EnabledByDefault=true\n")
    return rects_all


if __name__ == "__main__":
    allr = {}
    for m in ("light", "dark"):
        allr[m] = build(m)
    json.dump(allr, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "rects.json"), "w"))
    print("generated TomoLight and TomoDark")
