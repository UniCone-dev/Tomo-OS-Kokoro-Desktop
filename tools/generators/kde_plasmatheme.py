#!/usr/bin/env python3
"""Plasma Style "Kokoro": soft neumorphic rounded surfaces.
All fills use the `current-color-scheme` mechanism (classes ColorScheme-*), so one set of SVGs follows the global
colour scheme (light/dark). Structure follows KDE's default (Breeze) theme: element ids top/left/center/...,
hint-*-margin, hint-*-inset, mask-*, shadow-*."""
import json, os, math

CLASS_COLORS = {
    False: dict(Text="#56617D", Background="#E6EBF4", Highlight="#7C86D6", HighlightedText="#FFFFFF", ViewText="#56617D", ViewBackground="#F3F6FC",
                ViewHover="#9AA3E8", ViewFocus="#7C86D6", ButtonText="#56617D", ButtonBackground="#E9EEF7", ButtonHover="#9AA3E8", ButtonFocus="#7C86D6",
                PositiveText="#64A67A", NeutralText="#E5A04C", NegativeText="#DC5F6E"),
}

def style_block():
    c = CLASS_COLORS[False]
    css = "".join(f".ColorScheme-{k} {{ color:{v}; stop-color:{v}; }}\n" for k, v in c.items())
    return f'<style type="text/css" id="current-color-scheme">\n{css}</style>'


class Sheet:
    """Collects SVG fragments, tracks the used canvas size and records the layout of 9-patch blocks."""
    def __init__(self):
        self.parts = []; self.defs = []; self.w = 0; self.h = 0; self.layout = {}; self.n = 0

    def gid(self, p):
        self.n += 1; return f"{p}{self.n}"

    def grow(self, w, h):
        self.w = max(self.w, w); self.h = max(self.h, h)

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
                f'<defs>{style_block()}{"".join(self.defs)}</defs>{"".join(self.parts)}</svg>\n')


def corner_path(kind, x, y, R):
    if kind == "topleft": return f"M{x+R},{y} L{x+R},{y+R} L{x},{y+R} A{R},{R} 0 0 1 {x+R},{y} Z"
    if kind == "topright": return f"M{x},{y} L{x},{y+R} L{x+R},{y+R} A{R},{R} 0 0 0 {x},{y} Z"
    if kind == "bottomleft": return f"M{x+R},{y} L{x},{y} A{R},{R} 0 0 0 {x+R},{y+R} Z"
    return f"M{x},{y} L{x+R},{y} A{R},{R} 0 0 1 {x},{y+R} Z"           # bottomright


def rim_fill(kind, x, y, R):
    """1px rim as a FILLED ring segment (strokes would enlarge the element bounds and break tiling)."""
    r = R - 1
    if kind == "topleft": return f"M{x},{y+R} A{R},{R} 0 0 1 {x+R},{y} L{x+R},{y+1} A{r},{r} 0 0 0 {x+1},{y+R} Z"
    if kind == "topright": return f"M{x},{y} A{R},{R} 0 0 1 {x+R},{y+R} L{x+R-1},{y+R} A{r},{r} 0 0 0 {x},{y+1} Z"
    if kind == "bottomleft": return f"M{x+R},{y+R} A{R},{R} 0 0 1 {x},{y} L{x+1},{y} A{r},{r} 0 0 0 {x+R},{y+R-1} Z"
    return f"M{x+R},{y} A{R},{R} 0 0 1 {x},{y+R} L{x},{y+R-1} A{r},{r} 0 0 0 {x+R-1},{y} Z"


def frame(sh, name, x0, y0, R, E=8, cls="ColorScheme-Background", alpha=1.0, rim=0.14, mask=False, rim_cls="ColorScheme-Text"):
    """9-patch frame whose element ids are f'{name}{part}' (name like '' or 'hover-')."""
    fill = f'class="{cls}" style="fill:currentColor;fill-opacity:{alpha};stroke:none"'
    rimst = f'class="{rim_cls}" style="fill:currentColor;fill-opacity:{rim};stroke:none"'
    X = {"l": x0, "m": x0 + R, "r": x0 + R + E}
    Y = {"t": y0, "m": y0 + R, "b": y0 + R + E}
    pid = lambda part: f'{name}{"mask-" if mask else ""}{part}'
    out = []
    # corners
    for kind, (cx, cy) in {"topleft": ("l", "t"), "topright": ("r", "t"), "bottomleft": ("l", "b"), "bottomright": ("r", "b")}.items():
        d = corner_path(kind, X[cx], Y[cy], R)
        g = f'<path d="{d}" {fill}/>'
        if rim and not mask: g += f'<path d="{rim_fill(kind, X[cx], Y[cy], R)}" {rimst}/>'
        out.append(f'<g id="{pid(kind)}">{g}</g>')
    # edges
    def edge(part, x, y, w, h, line):
        g = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {fill}/>'
        if rim and not mask and line: g += f'<rect x="{line[0]}" y="{line[1]}" width="{line[2]}" height="{line[3]}" {rimst}/>'
        out.append(f'<g id="{pid(part)}">{g}</g>')
    edge("top", X["m"], Y["t"], E, R, (X["m"], Y["t"], E, 1))
    edge("bottom", X["m"], Y["b"], E, R, (X["m"], Y["b"] + R - 1, E, 1))
    edge("left", X["l"], Y["m"], R, E, (X["l"], Y["m"], 1, E))
    edge("right", X["r"], Y["m"], R, E, (X["r"] + R - 1, Y["m"], 1, E))
    edge("center", X["m"], Y["m"], E, E, None)
    sh.parts.append("".join(out))
    sh.layout[(mask, name)] = dict(x0=x0, y0=y0, R=R, E=E)
    return 2 * R + E, 2 * R + E


def shadow(sh, name, x0, y0, S, E=8, a=0.24):
    def lin(x1, y1, x2, y2):
        i = sh.gid("sg")
        sh.defs.append(f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="#000" stop-opacity="{a if (x1,y1)==(1,1) else 0}"/>'
                       f'<stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>')
        return i
    def lg(x1, y1, x2, y2, a1, a2):
        i = sh.gid("sg")
        sh.defs.append(f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="#000" stop-opacity="{a1}"/>'
                       f'<stop offset=".45" stop-color="#000" stop-opacity="{a2 + (a1 - a2) * 0.28:.3f}"/><stop offset="1" stop-color="#000" stop-opacity="{a2}"/></linearGradient>')
        return i
    def rg(cx, cy):
        i = sh.gid("sr")
        sh.defs.append(f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="1" fx="{cx}" fy="{cy}"><stop offset="0" stop-color="#000" stop-opacity="{a}"/>'
                       f'<stop offset=".45" stop-color="#000" stop-opacity="{a * 0.28:.3f}"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
        return i
    X = {"l": x0, "m": x0 + S, "r": x0 + S + E}; Y = {"t": y0, "m": y0 + S, "b": y0 + S + E}
    sz = {"l": S, "m": E, "r": S, "t": S, "b": S}
    parts = []
    def rect(part, cx, cy, fill):
        parts.append(f'<rect id="{name}shadow-{part}" x="{X[cx]}" y="{Y[cy]}" width="{sz[cx]}" height="{sz[cy]}" fill="url(#{fill})"/>')
    rect("top", "m", "t", lg(0, 0, 0, 1, 0, a)); rect("bottom", "m", "b", lg(0, 0, 0, 1, a, 0))
    rect("left", "l", "m", lg(0, 0, 1, 0, 0, a)); rect("right", "r", "m", lg(0, 0, 1, 0, a, 0))
    rect("topleft", "l", "t", rg(1, 1)); rect("topright", "r", "t", rg(0, 1))
    rect("bottomleft", "l", "b", rg(1, 0)); rect("bottomright", "r", "b", rg(0, 0))
    parts.append(f'<rect id="{name}shadow-center" x="{X["m"]}" y="{Y["m"]}" width="{E}" height="{E}" fill="#000" fill-opacity="0.002"/>')
    sh.parts.append("".join(parts))
    return 2 * S + E, 2 * S + E


def hints(sh, name, x0, y0, margins, insets=(0, 0, 0, 0), shadow_margins=None):
    """margins = (top, bottom, left, right) in px; each hint is a rect of that size (width/height is the value)."""
    t, b, l, r = margins
    it, ib, il, ir = insets
    P = []
    ids = [("hint-top-margin", 4, t), ("hint-bottom-margin", 4, b), ("hint-left-margin", l, 4), ("hint-right-margin", r, 4),
           ("hint-top-inset", 4, it), ("hint-bottom-inset", 4, ib), ("hint-left-inset", il, 4), ("hint-right-inset", ir, 4)]
    ids.append(("hint-stretch-borders", 4, 4))
    if shadow_margins:
        st, sb, sl, sr = shadow_margins
        ids += [("shadow-hint-top-margin", 4, st), ("shadow-hint-bottom-margin", 4, sb), ("shadow-hint-left-margin", sl, 4), ("shadow-hint-right-margin", sr, 4),
                ("shadow-hint-top-inset", 4, 0), ("shadow-hint-bottom-inset", 4, 0), ("shadow-hint-left-inset", 0, 4), ("shadow-hint-right-inset", 0, 4)]
    x = x0
    for i, (n, w, h) in enumerate(ids):
        w = max(w, 0.000001) if "inset" in n and w == 0 else w
        h = max(h, 0.000001) if "inset" in n and h == 0 else h
        P.append(f'<rect id="{name}{n}" x="{x}" y="{y0}" width="{w}" height="{h}" fill="#ff00ff" fill-opacity="0.001"/>')
        x += max(w, 4) + 4
    sh.parts.append("".join(P))
    return x - x0, max(max(t, b, 4), 4)


def block(sh, y, name, R, margins, S=0, alpha=1.0, cls="ColorScheme-Background", rim=0.14, mask=True, E=8, shadow_a=0.24, floating_pad=0):
    """Draw frame (+ mask + shadow + hints) stacked at row y; returns next free y."""
    w, h = frame(sh, name, 0, y, R, E, cls, alpha, rim)
    sh.grow(w, y + h)
    x = w + 8
    if mask:
        frame(sh, name, x, y, R, E, "ColorScheme-Background", 1.0, 0, mask=True); sh.grow(x + w, y + h); x += w + 8
    if S:
        sw, shh = shadow(sh, name, x, y, S, E, shadow_a); sh.grow(x + sw, y + shh); x += sw + 8
    hw, hh = hints(sh, name, x, y, margins, shadow_margins=(S, S, S, S) if S else None)
    sh.grow(x + hw, y + max(h, hh))
    return y + max(h, (shh if S else 0)) + 8


def surface_svg(variants, opacity):
    """variants: list of dicts(name,R,margins,S,...). Returns (svg, sheet)."""
    sh = Sheet(); y = 0
    for v in variants:
        v = dict(v); v.setdefault("alpha", opacity)
        y = block(sh, y, **v)
    return sh.svg(), sh


# ---------------------------------------------------------------- specific files
def background_svg(op):      # desktop widgets / applet backgrounds
    return surface_svg([dict(name="", R=20, margins=(14, 14, 14, 14), S=22)], op)

def panel_svg(op):
    return surface_svg([
        dict(name="", R=8, margins=(4, 4, 6, 6), S=14, rim=0.10),
        dict(name="floating-", R=18, margins=(6, 6, 10, 10), S=20, rim=0.12),
        dict(name="thick-", R=8, margins=(4, 4, 6, 6), S=0, mask=True),
    ], op)

def dialog_svg(op):
    return surface_svg([dict(name="", R=24, margins=(20, 20, 20, 20), S=28)], op)

def tooltip_svg(op):
    return surface_svg([dict(name="", R=14, margins=(10, 10, 12, 12), S=18, alpha=min(1.0, op + 0.1))], op)

def viewitem_svg():
    sh = Sheet(); y = 0
    for name, cls, a in (("normal-", "ColorScheme-ViewBackground", 0.001), ("hover-", "ColorScheme-ViewHover", 0.22), ("selected-", "ColorScheme-Highlight", 0.34),
                         ("selected+hover-", "ColorScheme-Highlight", 0.48), ("focus-", "ColorScheme-ViewFocus", 0.18)):
        y = block(sh, y, name, 10, (6, 6, 8, 8), 0, a, cls, 0.0 if a < 0.01 else 0.10, mask=False)
    return sh.svg(), sh

def menubaritem_svg():
    sh = Sheet(); y = 0
    for name, cls, a in (("normal-", "ColorScheme-Background", 0.001), ("hover-", "ColorScheme-ButtonHover", 0.25), ("pressed-", "ColorScheme-ButtonFocus", 0.35)):
        y = block(sh, y, name, 10, (4, 4, 8, 8), 0, a, cls, 0.0 if a < 0.01 else 0.10, mask=False)
    return sh.svg(), sh

def tasks_svg():
    sh = Sheet(); y = 0
    states = (("focus", "ColorScheme-Highlight", 0.30), ("hover", "ColorScheme-Text", 0.10), ("attention", "ColorScheme-NeutralText", 0.38),
              ("minimized", "ColorScheme-Text", 0.05), ("normal", "ColorScheme-Background", 0.001), ("progress", "ColorScheme-Highlight", 0.55))
    for orient in ("", "north-", "west-", "east-"):
        for st, cls, a in states:
            y = block(sh, y, f"{orient}{st}-", 14, (5, 5, 8, 8), 0, a, cls, 0.0 if a < 0.01 else 0.08, mask=False)
    return sh.svg(), sh


def clock_svg():
    """Neumorphic analog clock. 200x200; hands are symmetric about the centre (invisible rect) so Plasma rotates them correctly."""
    inv = lambda x, y, w, h: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" style="opacity:0.01;fill:currentColor"/>'
    ticks = "".join(f'<rect x="98.5" y="18" width="3" height="{10 if i % 3 == 0 else 5}" rx="1.5" transform="rotate({i * 30} 100 100)" style="fill:currentColor;fill-opacity:{0.75 if i % 3 == 0 else 0.4}"/>' for i in range(12))
    face = (f'<g id="ClockFace" class="ColorScheme-Text">'
            f'<circle cx="100" cy="104" r="92" style="fill:#000;fill-opacity:0.10"/>'
            f'<circle cx="100" cy="100" r="92" class="ColorScheme-Background" style="fill:currentColor"/>'
            f'<circle cx="100" cy="100" r="92" style="fill:none;stroke:currentColor;stroke-opacity:0.14"/>'
            f'<circle cx="100" cy="100" r="80" style="fill:none;stroke:currentColor;stroke-opacity:0.06;stroke-width:3"/>'
            f'{ticks}{inv(0, 0, 200, 200)}</g>')
    def hand(i, cls, L, w, op, tail=0):
        top = 100 - L
        return (f'<g id="{i}" class="{cls}" style="fill:currentColor;fill-opacity:{op}">{inv(100 - w / 2 - 2, top - 2, w + 4, 2 * L + 4)}'
                f'<rect x="{100 - w / 2}" y="{top}" width="{w}" height="{L + tail}" rx="{w / 2}" style="fill:currentColor;fill-opacity:{op}"/></g>')
    def shadow_hand(i, L, w):
        top = 100 - L
        return (f'<g id="{i}" style="opacity:0.12;fill:#000">{inv(100 - w / 2 - 2, top - 2, w + 4, 2 * L + 4)}'
                f'<rect x="{100 - w / 2}" y="{top}" width="{w}" height="{L}" rx="{w / 2}" style="fill:#000"/></g>')
    parts = [face,
             shadow_hand("HourHandShadow", 50, 9), shadow_hand("MinuteHandShadow", 72, 6), shadow_hand("SecondHandShadow", 82, 2.4),
             hand("HourHand", "ColorScheme-Text", 50, 9, 0.9), hand("MinuteHand", "ColorScheme-Text", 72, 6, 0.8),
             f'<g id="SecondHand" class="ColorScheme-ButtonFocus" style="fill:currentColor">{inv(97, 14, 6, 172)}<rect x="98.8" y="18" width="2.4" height="92" rx="1.2" style="fill:currentColor"/><circle cx="100" cy="100" r="5" style="fill:currentColor"/></g>',
             '<circle id="HandCenterScrew" cx="100" cy="100" r="3" class="ColorScheme-Background" style="fill:currentColor;opacity:0.95"/>',
             '<ellipse id="Glass" cx="78" cy="58" rx="46" ry="26" transform="rotate(-24 78 58)" style="fill:#fff;opacity:0.12"/>',
             '<rect id="hint-hands-shadow-offset-to-south" x="100" y="70" width="4" height="3" style="fill:#008000"/>']
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 200 200"><defs>{style_block()}</defs>{"".join(parts)}</svg>\n')


def metadata(name, desc):
    return json.dumps({"KPlugin": {"Authors": [{"Name": "UniCone-dev"}], "Description": desc, "Id": name, "License": "MIT", "Name": name, "Version": "1.0"},
                       "KPackageStructure": "Plasma/Theme"}, indent=4, ensure_ascii=False) + "\n"


def build(out):
    import kde_colors as KC
    layouts = {}
    for T, folder, pretty in ((KC.LIGHT, "Kokoro", "Kokoro"), (KC.DARK, "Kokoro-Dark", "Kokoro Dark")):
        root = os.path.join(out, "PlasmaTheme", folder)
        def w(path, s):
            p = os.path.join(root, path); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "w").write(s)
        for sub, op in (("", 1.0), ("solid/", 1.0), ("translucent/", 0.76)):
            w(f"{sub}widgets/background.svg", background_svg(op)[0])
            w(f"{sub}widgets/panel-background.svg", panel_svg(op if sub else 0.86)[0])
            w(f"{sub}dialogs/background.svg", dialog_svg(op)[0])
            w(f"{sub}widgets/tooltip.svg", tooltip_svg(op)[0])
        w("widgets/viewitem.svg", viewitem_svg()[0]); w("widgets/menubaritem.svg", menubaritem_svg()[0])
        w("widgets/tasks.svg", tasks_svg()[0]); w("widgets/clock.svg", clock_svg())
        w("colors", KC.scheme(T))
        w("plasmarc", "[Wallpaper]\ndefaultWallpaperTheme=Kokoro\ndefaultFileSuffix=.jpg\ndefaultWidth=3840\ndefaultHeight=2160\n\n"
                      "[ContrastEffect]\nenabled=true\ncontrast=0.2\nintensity=1.15\nsaturation=1.4\n\n[AdaptiveTransparency]\nenabled=true\n")
        w("metadata.json", metadata(folder, f"{pretty} - soft neumorphic Plasma style for Kokoro Desktop (Tomo OS)"))
    return layouts


if __name__ == "__main__":
    import sys
    build(sys.argv[1] if len(sys.argv) > 1 else "out")
    print("plasma theme built")
