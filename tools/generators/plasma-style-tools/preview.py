#!/usr/bin/env python3
"""Approximate Plasma's FrameSvg nine-slice rendering to preview the generated themes (needs wkhtmltoimage)."""
import json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
RECTS = json.load(open(os.path.join(HERE, "rects.json")))


def inner(theme, rel):
    s = open(os.path.join(ROOT, theme, rel + ".svg")).read()
    s = re.sub(r"^<\?xml[^>]*\?>\s*", "", s)
    m = re.search(r"<svg[^>]*>(.*)</svg>", s, re.S)
    return m.group(1)


def slice_(content, r, x, y, w, h):
    rx, ry, rw, rh = r
    return (f'<svg style="position:absolute;left:{x}px;top:{y}px;overflow:hidden" width="{w}" height="{h}" '
            f'viewBox="{rx} {ry} {rw} {rh}" preserveAspectRatio="none">{content}</svg>')


def frame(theme, mode, rel, W, H, x, y, prefix="", shadow=True):
    rects = RECTS[mode][rel]
    P = (prefix + "-") if prefix else ""
    c = inner(theme, rel)
    out = []
    g = lambda n: rects[P + n]
    tl, tr, bl, br = g("topleft"), g("topright"), g("bottomleft"), g("bottomright")
    top, bot, lef, rig, cen = g("top"), g("bottom"), g("left"), g("right"), g("center")
    if shadow and "shadow-top" in rects:
        S, T, B, I = rects["shadow-meta"]
        s_ = lambda n: rects["shadow-" + n]
        stl, stt, str_, sl, sr, sbl, sb, sbr = (s_("topleft"), s_("top"), s_("topright"), s_("left"), s_("right"),
                                               s_("bottomleft"), s_("bottom"), s_("bottomright"))
        out += [slice_(c, stl, x - S, y - T, stl[2], stl[3]),
                slice_(c, stt, x + I, y - T, W - 2 * I, stt[3]),
                slice_(c, str_, x + W - I, y - T, str_[2], str_[3]),
                slice_(c, sl, x - S, y + I, sl[2], H - 2 * I),
                slice_(c, sr, x + W - I, y + I, sr[2], H - 2 * I),
                slice_(c, sbl, x - S, y + H - I, sbl[2], sbl[3]),
                slice_(c, sb, x + I, y + H - I, W - 2 * I, sb[3]),
                slice_(c, sbr, x + W - I, y + H - I, sbr[2], sbr[3])]
    out += [slice_(c, cen, x + lef[2], y + top[3], W - lef[2] - rig[2], H - top[3] - bot[3]),
            slice_(c, top, x + tl[2], y, W - tl[2] - tr[2], top[3]),
            slice_(c, bot, x + bl[2], y + H - bot[3], W - bl[2] - br[2], bot[3]),
            slice_(c, lef, x, y + tl[3], lef[2], H - tl[3] - bl[3]),
            slice_(c, rig, x + W - rig[2], y + tr[3], rig[2], H - tr[3] - br[3]),
            slice_(c, tl, x, y, tl[2], tl[3]), slice_(c, tr, x + W - tr[2], y, tr[2], tr[3]),
            slice_(c, bl, x, y + H - bl[3], bl[2], bl[3]), slice_(c, br, x + W - br[2], y + H - br[3], br[2], br[3])]
    return "\n".join(out)


def build(mode):
    theme = "TomoLight" if mode == "light" else "TomoDark"
    L = mode == "light"
    text = "#3e3a4a" if L else "#f6ecff"
    bg = ("linear-gradient(135deg,#b9d6f2 0%,#d9c6ec 50%,#f7c4de 100%)" if L
          else "linear-gradient(135deg,#1d1a3a 0%,#3a2f66 55%,#5a3a70 100%)")
    parts = []
    # dialog
    parts.append(frame(theme, mode, "dialogs/background", 380, 250, 60, 50))
    parts.append(f'<div style="position:absolute;left:84px;top:72px;color:{text};font:600 17px sans-serif">Application Launcher</div>')
    for i in range(4):
        parts.append(f'<div style="position:absolute;left:84px;top:{112 + i * 38}px;width:330px;height:30px;"></div>')
    parts.append(frame(theme, mode, "widgets/viewitem", 332, 34, 84, 146, "hover", shadow=False))
    parts.append(frame(theme, mode, "widgets/viewitem", 332, 34, 84, 184, "selected", shadow=False))
    for i, t in enumerate(["Dolphin", "Hovered item", "Selected item", "Konsole"]):
        parts.append(f'<div style="position:absolute;left:100px;top:{114 + i * 38}px;color:{text};font:14px sans-serif">{t}</div>')
    # widgets
    parts.append(frame(theme, mode, "widgets/background", 230, 120, 500, 50))
    parts.append(f'<div style="position:absolute;left:500px;top:84px;width:230px;text-align:center;color:{text};font:700 34px sans-serif">15:16</div>')
    parts.append(frame(theme, mode, "widgets/translucentbackground", 230, 100, 780, 50, shadow=False))
    parts.append(f'<div style="position:absolute;left:780px;top:84px;width:230px;text-align:center;color:{text};font:600 16px sans-serif">translucent</div>')
    # tooltip
    parts.append(frame(theme, mode, "widgets/tooltip", 170, 44, 520, 230))
    parts.append(f'<div style="position:absolute;left:536px;top:241px;color:{text};font:13px sans-serif">Tooltip text</div>')
    # panels
    cols = ["#ffd36e", "#a99bff", "#74cdbf", "#ff9fa0", "#7fc8f8", "#f8a6c8", "#a6e6cb"]
    parts.append(frame(theme, mode, "widgets/panel-background", 470, 62, 60, 340, "floating"))
    for i, cc in enumerate(cols):
        parts.append(f'<div style="position:absolute;left:{80 + i * 62}px;top:{352 + 0}px;width:40px;height:40px;border-radius:12px;background:{cc}"></div>')
    parts.append(frame(theme, mode, "widgets/tasks", 52, 52, 80 + 62 * 1 - 6, 346 - 0, "focus", shadow=False))
    parts.append(frame(theme, mode, "widgets/tasks", 52, 52, 80 + 62 * 3 - 6, 346 - 0, "hover", shadow=False))
    parts.append(frame(theme, mode, "widgets/tasks", 52, 52, 80 + 62 * 5 - 6, 346 - 0, "attention", shadow=False))
    parts.append(f'<div style="position:absolute;left:60px;top:312px;color:{text};font:12px sans-serif">floating panel + task buttons (focus / hover / attention)</div>')
    parts.append(frame(theme, mode, "widgets/panel-background", 470, 56, 60, 450, "south", shadow=False))
    parts.append(f'<div style="position:absolute;left:80px;top:468px;color:{text};font:13px sans-serif">south-edge panel, 56 px thick</div>')
    parts.append(frame(theme, mode, "widgets/panel-background", 470, 48, 60, 530, "north", shadow=False))
    parts.append(f'<div style="position:absolute;left:80px;top:546px;color:{text};font:13px sans-serif">north-edge panel, 48 px thick (the minimum)</div>')
    html = (f'<html><body style="margin:0"><div style="position:relative;width:1060px;height:620px;background:{bg};overflow:hidden">'
            + "\n".join(parts) + "</div></body></html>")
    p = os.path.join(HERE, f"preview-{mode}.html")
    open(p, "w").write(html)
    out = os.path.join(ROOT, f"preview-{mode}.png")
    subprocess.run(["wkhtmltoimage", "--enable-local-file-access", "--width", "1060", "--height", "620", p, out],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
    os.remove(p)
    print("wrote", out)


if __name__ == "__main__":
    for m in (sys.argv[1:] or ["light", "dark"]):
        build(m)
