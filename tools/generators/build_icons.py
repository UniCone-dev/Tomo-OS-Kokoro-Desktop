#!/usr/bin/env python3
"""Limeless icon theme generator: Soft Neumorphism + Modern Japanese colours.
Produces Icons/Limeless and Icons/Limeless-Dark (scalable SVG, rounded-square tiles)."""
import os, math, sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"

# ---------- Modern Japanese palette (muted) ----------
J = dict(
    sakura=("#F6B8C6", "#E88CA3"),   # 桜
    asagi=("#86CBDD", "#4E9BBF"),    # 浅葱
    kincha=("#F4CD7E", "#E5A04C"),   # 金茶
    fuji=("#B4B8EE", "#7C86D6"),     # 藤
    matcha=("#A5D0A4", "#64A67A"),   # 抹茶
    shu=("#F2929B", "#DC5F6E"),      # 朱
    kon=("#5E89B0", "#35597E"),      # 紺
    sumi=("#5D647C", "#2F3447"),     # 墨
    nezumi=("#B3B9C8", "#808799"),   # 鼠
    ume=("#C9A7D6", "#9A74B2"),      # 梅紫
    cha=("#D4B08C", "#A57F5A"),      # 茶
    wakatake=("#7FCBBE", "#42958F"), # 若竹
    sora=("#7DB4F0", "#3F7FD8"),     # 空
    daidai=("#F7B27A", "#EC8140"),   # 橙
)

LIGHT = dict(name="Limeless", base="#E6EBF4", hl="#FFFFFF", hlo=".95", sh="#A9B5CE", sho=".60",
             pale1="#F7F9FD", pale2="#DDE4F1", ink="#5A6580", inkl="#8E99B5", dark=False, mixk="#FFFFFF", mixa=0.0,
             rim="#FFFFFF", rimo=".55")
DARK = dict(name="Limeless-Dark", base="#232836", hl="#3A4259", hlo=".70", sh="#0C0E14", sho=".80",
            pale1="#313850", pale2="#1E2330", ink="#C3CBE2", inkl="#7C87A5", dark=True, mixk="#1A1E2A", mixa=0.30,
            rim="#FFFFFF", rimo=".10")


def mix(h, k, a):
    h = h.lstrip("#"); k = k.lstrip("#")
    r = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    q = [int(k[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02X%02X%02X" % tuple(round(r[i] * (1 - a) + q[i] * a) for i in range(3))


# ---------- tiny SVG helpers ----------
def R(x, y, w, h, r=0, f="#fff", o=1, extra=""):
    op = "" if "opacity=" in extra else f'opacity="{o}"'
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" {op} {extra}/>'

def C(cx, cy, r, f="#fff", o=1, extra=""):
    op = "" if "opacity=" in extra else f'opacity="{o}"'
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{f}" {op} {extra}/>'

def P(d, f="none", s=None, sw=0, o=1, extra=""):
    st = f'stroke="{s}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"' if s else ""
    return f'<path d="{d}" fill="{f}" {st} opacity="{o}" {extra}/>'

def G(inner, tf=""):
    return f'<g transform="{tf}">{inner}</g>'

def poly(pts, f="#fff", o=1):
    return f'<polygon points="{pts}" fill="{f}" opacity="{o}"/>'


# ---------- tile wrapper ----------
def svg_tile(T, kind, c, glyph, uid, flat=False):
    """kind: color | pale | dark"""
    d = T["dark"]
    if kind == "color":
        c1, c2 = (mix(c[0], T["mixk"], T["mixa"]), mix(c[1], T["mixk"], T["mixa"]))
    elif kind == "pale":
        c1, c2 = T["pale1"], T["pale2"]
    else:  # fixed dark tile
        c1, c2 = c
    filt = f'''<filter id="n{uid}" x="-25%" y="-25%" width="150%" height="155%" color-interpolation-filters="sRGB">
<feGaussianBlur in="SourceAlpha" stdDeviation="2.6" result="b1"/><feOffset in="b1" dx="-2" dy="-2" result="o1"/>
<feFlood flood-color="{T['hl']}" flood-opacity="{T['hlo']}"/><feComposite in2="o1" operator="in" result="hl"/>
<feGaussianBlur in="SourceAlpha" stdDeviation="3.6" result="b2"/><feOffset in="b2" dx="2.6" dy="4" result="o2"/>
<feFlood flood-color="{T['sh']}" flood-opacity="{T['sho']}"/><feComposite in2="o2" operator="in" result="sh"/>
<feMerge><feMergeNode in="sh"/><feMergeNode in="hl"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'''
    defs = f'''<defs>{filt}
<linearGradient id="g{uid}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>
<linearGradient id="s{uid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="{'.28' if kind!='pale' else '.6'}"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/></linearGradient>
</defs>'''
    tile = (f'<rect x="16" y="16" width="96" height="96" rx="27" fill="url(#g{uid})" filter="url(#n{uid})"/>'
            f'<rect x="16" y="16" width="96" height="96" rx="27" fill="url(#s{uid})"/>'
            f'<rect x="16.6" y="16.6" width="94.8" height="94.8" rx="26.4" fill="none" stroke="{T["rim"]}" stroke-opacity="{T["rimo"]}" stroke-width="1.2"/>')
    if flat:
        tile = (f'<rect x="8" y="8" width="112" height="112" rx="32" fill="url(#g{uid})"/>'
                f'<rect x="8" y="8" width="112" height="112" rx="32" fill="url(#s{uid})"/>')
        glyph = f'<g transform="translate(64 64) scale(1.17) translate(-64 -64)">{glyph}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{defs}{tile}{glyph}</svg>\n')


# =====================================================================
#                           GLYPHS  (centre = 64,64)
# =====================================================================
W = "#FFFFFF"

def gear(cx, cy, r, teeth, f, hole, hf):
    s = C(cx, cy, r, f)
    for i in range(teeth):
        s += G(R(cx - 5, cy - r - 8, 10, 14, 3, f), f"rotate({i * 360 / teeth} {cx} {cy})")
    s += C(cx, cy, hole, hf)
    return s

def g_librewolf(T, c):
    return (P("M38 40 L52 58 H76 L90 40 L94 70 Q64 104 34 70 Z", W) +
            P("M52 58 L64 52 L76 58", "none", c[1], 0) +
            C(52, 70, 3.6, c[1]) + C(76, 70, 3.6, c[1]) + P("M58 84 Q64 90 70 84 Q64 80 58 84Z", c[1]))

def g_keepass(T, c):
    return (P("M64 32 L91 42 V65 Q91 86 64 97 Q37 86 37 65 V42 Z", W) +
            C(64, 59, 8, c[1]) + R(60.5, 62, 7, 18, 3.5, c[1]))

def doc_base(c, body=W):
    return (R(39, 29, 50, 70, 8, body) + P("M73 29 H81 Q89 29 89 37 V45 H81 Q73 45 73 37Z", c[0], o=0.0))

def g_writer(T, c):
    s = R(39, 29, 50, 70, 9, W)
    for i, w in enumerate((32, 32, 32, 20)):
        s += R(48, 44 + i * 11, w, 5, 2.5, c[1], .85)
    s += P("M78 90 L98 62", "none", c[0], 0) + G(R(80, 62, 8, 34, 4, c[1]) + poly("80,96 88,96 84,104", c[1]), "rotate(32 84 80)")
    return s

def g_calc_sheet(T, c):
    s = R(38, 29, 52, 70, 9, W)
    s += R(46, 40, 36, 8, 3, c[1], .9)
    for r in range(3):
        for k in range(2):
            s += R(46 + k * 19, 54 + r * 15, 17, 11, 3, c[1], .55 + .15 * ((r + k) % 2))
    return s

def g_impress(T, c):
    return (R(33, 37, 62, 44, 8, W) + poly("57,49 57,69 76,59", c[1]) +
            R(61, 81, 6, 12, 2, W) + R(48, 91, 32, 6, 3, W))

def g_draw(T, c):
    return (R(36, 38, 56, 52, 9, W) + C(54, 56, 7, c[1], .9) + poly("40,84 58,64 68,76 78,66 88,84", c[1], .9))

def g_base(T, c):
    s = ""
    for y in (36, 54, 72):
        s += R(38, y, 52, 14, 7, W)
    s += R(38, 90, 52, 6, 3, W, .85)
    return s

def g_math(T, c):
    return (R(36, 36, 56, 56, 12, W) + R(46, 52, 14, 4, 2, c[1]) + R(51, 47, 4, 14, 2, c[1]) +
            R(68, 52, 14, 4, 2, c[1]) + R(46, 72, 14, 4, 2, c[1]) +
            G(R(46, 72, 14, 4, 2, c[1]), "rotate(0)") + P("M68 68 L82 82 M82 68 L68 82", "none", c[1], 4))

def g_startcenter(T, c):
    return (R(34, 34, 28, 28, 8, W) + R(66, 34, 28, 28, 8, W, .85) + R(34, 66, 28, 28, 8, W, .85) + R(66, 66, 28, 28, 8, W, .7))

def g_krita(T, c):
    return (G(R(58, 26, 12, 42, 6, W) + R(58, 68, 12, 9, 2, W, .75) + P("M58 77 Q64 104 70 77 Z", W), "rotate(38 64 64)") +
            C(38, 88, 5, W, .85))

def g_calculator(T, c):
    ink = T["ink"]; org = "#F59A4A"
    s = R(28, 28, 33, 33, 9, T["pale1"] if not T["dark"] else T["pale1"], 1, f'stroke="{T["hl"]}" stroke-opacity=".6"')
    s = ""
    for (x, y) in ((28, 28), (67, 28), (28, 67)):
        s += R(x, y, 33, 33, 9, "#FFFFFF" if not T["dark"] else "#3B4360", 1, 'opacity="1"')
    s += R(67, 67, 33, 33, 9, org)
    s += R(37, 43.5, 15, 4.5, 2.2, ink) + R(42.2, 38.3, 4.5, 15, 2.2, ink)            # +
    s += R(76, 43.5, 15, 4.5, 2.2, ink)                                                # -
    s += P("M38 74 L51 87 M51 74 L38 87", "none", ink, 4.5)                             # x
    s += R(76, 76, 15, 4.5, 2.2, "#fff") + R(76, 85, 15, 4.5, 2.2, "#fff")             # =
    return s

def g_files(T, c):
    return (P("M31 44 Q31 37 38 37 H55 L63 45 H90 Q97 45 97 52 V86 Q97 93 90 93 H38 Q31 93 31 86 Z", "#EBB550") +
            R(31, 54, 66, 39, 8, "#F8D77C") + R(31, 54, 66, 6, 3, "#fff", .35))

def g_texteditor(T, c):
    s = R(40, 28, 46, 70, 9, "#FFFFFF" if not T["dark"] else "#3B4360")
    for i, w in enumerate((30, 30, 22)):
        s += R(48, 44 + i * 11, w, 5, 2.5, T["inkl"], .9)
    s += G(R(76, 52, 10, 40, 5, "#F2A95A") + poly("76,92 86,92 81,104", "#F8D77C") + R(76, 52, 10, 8, 4, "#E88CA3"), "rotate(30 81 78)")
    return s

def g_settings(T, c):
    return gear(64, 64, 22, 8, W, 9, c[1])

def g_gimp(T, c):
    s = C(64, 76, 17, W) + C(42, 60, 8, W) + C(58, 44, 8.5, W) + C(76, 44, 8.5, W) + C(90, 60, 8, W)
    return s

def g_inkscape(T, c):
    return (P("M64 30 L84 64 Q84 74 75 80 L64 100 L53 80 Q44 74 44 64 Z", W) + C(64, 66, 5, c[1]) +
            P("M64 71 V96", "none", c[1], 3.2))

def g_vlc(T, c):
    return (poly("64,32 90,92 38,92", W) + poly("55,60 73,60 77,70 51,70", c[1], .55) + poly("49,76 79,76 82,86 46,86", c[1], .55) +
            R(34, 92, 60, 9, 4.5, W))

def g_obs(T, c):
    return (C(64, 64, 27, "none", 1, f'stroke="{W}" stroke-width="9" stroke-dasharray="44 9.7" stroke-linecap="round" transform="rotate(-20 64 64)"') +
            C(64, 64, 8, W))

def g_thunderbird(T, c):
    return (R(33, 42, 62, 46, 10, W) + P("M37 50 L64 72 L91 50", "none", c[1], 5) )

def g_shell(T, c):
    return (R(34, 34, 26, 26, 8, W) + R(68, 34, 26, 26, 8, W, .85) + R(34, 68, 26, 26, 8, W, .85) + R(68, 68, 26, 26, 13, W, .7))

def g_lock(T, c):
    return (P("M48 58 V50 Q48 34 64 34 Q80 34 80 50 V58", "none", W, 7) + R(38, 56, 52, 40, 11, W) +
            C(64, 73, 6, c[1]) + R(61, 76, 6, 11, 3, c[1]))

def g_key(T, c):
    return (C(48, 64, 15, "none", 1, f'stroke="{W}" stroke-width="8"') + R(60, 60.5, 38, 7.5, 3.7, W) +
            R(82, 66, 7, 12, 3, W) + R(93, 66, 7, 9, 3, W))

def g_network(T, c):
    s = P("M64 52 L40 80 M64 52 L88 80 M40 80 H88", "none", W, 4, .9)
    return s + C(64, 46, 11, W) + C(38, 82, 11, W) + C(90, 82, 11, W)

def g_terminal(T, c):
    return (R(30, 30, 68, 68, 15, "#3B4152", 1, f'stroke="{W}" stroke-width="0"') +
            P("M44 52 L58 63 L44 74", "none", "#F4F6FC", 5.5) + R(64, 74, 18, 5, 2.5, "#F4F6FC"))

def g_software(T, c):
    return (R(34, 48, 60, 50, 9, W, 1, "opacity=\".95\"") + P("M48 56 V46 Q48 32 64 32 Q80 32 80 46 V56", "none", W, 6) +
            P("M52 74 Q64 86 76 74", "none", c[1], 5.5))

def g_calendar(T, c):
    s = R(30, 30, 68, 68, 15, "#FFFFFF" if not T["dark"] else "#3B4360")
    s += P("M30 45 Q30 30 45 30 H83 Q98 30 98 45 V52 H30 Z", "#EE6A73")
    for r in range(3):
        for k in range(4):
            s += C(44 + k * 14.5, 64 + r * 12, 3.2, T["ink"], .75)
    return s

def g_loupe(T, c):
    return (R(32, 38, 64, 52, 10, W) + C(78, 54, 6, c[1], .9) + poly("38,82 56,60 68,74 77,66 90,82", c[1], .9))

def g_evince(T, c):
    return (R(40, 28, 48, 70, 9, W) + P("M52 70 Q64 40 70 56 Q74 68 52 70Z", "none", c[1], 3.2) + R(48, 80, 32, 5, 2.5, c[1], .85))

def g_music(T, c):
    return (P("M54 76 V40 L88 34 V70", "none", W, 7) + C(46, 78, 11, W) + C(80, 72, 11, W))

def g_video(T, c):
    return (R(32, 40, 64, 48, 10, W) + poly("58,52 58,76 79,64", c[1]))

def g_weather(T, c):
    return (C(76, 48, 14, "#FFE7A0") + R(34, 64, 58, 22, 11, W) + C(54, 60, 14, W) + C(72, 62, 12, W))

def g_clocks(T, c):
    return (C(64, 64, 30, W) + P("M64 46 V64 L77 72", "none", c[1], 6))

def g_characters(T, c):
    return (P("M44 90 L64 34 L84 90 M52 72 H76", "none", W, 8))

def g_maps(T, c):
    return (P("M64 98 C44 74 40 66 40 54 A24 24 0 0 1 88 54 C88 66 84 74 64 98Z", W) + C(64, 54, 9, c[1]))

def g_contacts(T, c):
    return (C(64, 50, 15, W) + P("M36 94 Q36 70 64 70 Q92 70 92 94 Z", W))

def g_disk(T, c):
    return (R(32, 50, 64, 34, 10, W) + C(82, 67, 4, c[1]) + R(40, 64, 24, 6, 3, c[1], .6))

def g_archive(T, c):
    return (R(34, 36, 60, 16, 6, W) + R(38, 54, 52, 40, 8, W) + R(54, 64, 20, 6, 3, c[1]))

def g_logs(T, c):
    s = R(34, 32, 60, 64, 10, W)
    for i in range(4):
        s += R(42, 44 + i * 13, 6, 5, 2.5, c[1]) + R(52, 44 + i * 13, 30 - (i % 2) * 8, 5, 2.5, c[1], .75)
    return s

def g_sysmon(T, c):
    return (R(32, 36, 64, 56, 10, W) + P("M40 72 L52 72 L58 52 L68 82 L76 62 L88 62", "none", c[1], 5))

def g_baobab(T, c):
    return (C(64, 64, 30, W) + P("M64 64 V34 A30 30 0 0 1 90 79 Z", c[1], o=.85) + P("M64 64 L38 79 A30 30 0 0 1 36 56 Z", c[1], o=.45))

def g_tweaks(T, c):
    s = ""
    for y, x in ((46, 54), (64, 78), (82, 46)):
        s += R(34, y - 2.5, 60, 5, 2.5, W, .75) + C(x, y, 9, W)
    return s

def g_boxes(T, c):
    return (poly("64,32 92,46 92,80 64,96 36,80 36,46", W) + P("M36 46 L64 62 L92 46 M64 62 V96", "none", c[1], 4))

def g_connections(T, c):
    return (R(32, 38, 64, 44, 9, W) + R(54, 82, 20, 8, 3, W) + R(44, 90, 40, 6, 3, W))

def g_puzzle(T, c):
    return (R(36, 48, 44, 44, 9, W) + C(58, 44, 9, W) + C(84, 70, 9, W))

def g_fontviewer(T, c):
    return (P("M38 92 L58 36 L78 92 M45 74 H71", "none", W, 8) + P("M84 92 V60 M84 60 H96", "none", W, 0))

def g_limeless(T, c):
    s = C(64, 64, 30, W)
    for i in range(8):
        s += G(P("M64 64 L64 38", "none", c[1], 3.4, .9), f"rotate({i * 45} 64 64)")
    return s + C(64, 64, 4.5, c[1])

def g_person(T, c):
    return C(64, 52, 13, W) + P("M38 92 Q38 70 64 70 Q90 70 90 92 Z", W)

def g_camera(T, c):
    return R(30, 44, 68, 46, 12, W) + R(46, 36, 22, 12, 5, W) + C(64, 67, 14, c[1]) + C(64, 67, 7, W, .6)

def g_prefnet(T, c):
    return g_network(T, c)

def g_book(T, c):
    return (P("M34 40 Q50 34 64 44 Q78 34 94 40 V90 Q78 84 64 94 Q50 84 34 90 Z", W) + P("M64 44 V94", "none", c[1], 3.4))

def g_print(T, c):
    return (R(42, 30, 44, 24, 5, W) + R(32, 50, 64, 32, 10, W) + R(42, 72, 44, 26, 5, "#fff") + R(48, 80, 32, 4, 2, c[1], .8) + R(48, 88, 22, 4, 2, c[1], .8))

def g_usb(T, c):
    return (R(48, 32, 32, 36, 5, "#F4F6FC") + R(56, 40, 6, 10, 2, "#444B5F") + R(66, 40, 6, 10, 2, "#444B5F") + R(42, 68, 44, 28, 7, "#2E3243"))

def g_drive(T, c):
    return (R(32, 52, 64, 32, 10, W) + C(82, 68, 4.5, c[1]) + R(40, 66, 26, 5, 2.5, c[1], .6))

def g_optical(T, c):
    return C(64, 64, 30, W) + C(64, 64, 10, c[1], .55) + C(64, 64, 4, W)

def g_monitor(T, c):
    return R(30, 36, 68, 46, 9, W) + R(54, 82, 20, 8, 2, W) + R(44, 90, 40, 6, 3, W)

def g_keyboard(T, c):
    s = R(28, 46, 72, 38, 9, W)
    for r in range(3):
        for k in range(6 if r < 2 else 4):
            s += R(36 + k * 10 + (12 if r == 2 else 0), 54 + r * 9, 6, 4, 2, c[1], .8)
    return s

def g_mouse(T, c):
    return R(44, 32, 40, 64, 20, W) + R(62, 40, 4, 16, 2, c[1])

def g_gamepad(T, c):
    return (R(28, 48, 72, 38, 19, W) + R(40, 60, 16, 5, 2.5, c[1]) + R(45.5, 54.5, 5, 16, 2.5, c[1]) + C(78, 58, 4, c[1]) + C(88, 67, 4, c[1]))

def g_phone(T, c):
    return R(44, 30, 40, 68, 10, W) + R(58, 88, 12, 4, 2, c[1])

def g_headphones(T, c):
    return P("M40 72 V64 Q40 38 64 38 Q88 38 88 64 V72", "none", W, 7) + R(36, 64, 14, 26, 6, W) + R(78, 64, 14, 26, 6, W)

def g_mic(T, c):
    return R(52, 30, 24, 42, 12, W) + P("M42 64 Q42 86 64 86 Q86 86 86 64 M64 86 V98", "none", W, 6)

def g_scanner(T, c):
    return R(30, 56, 68, 26, 9, W) + R(38, 66, 52, 5, 2.5, c[1]) + poly("40,56 88,56 94,40 46,40", W, .8)

# --- status / dialogs
def g_info(T, c):
    return R(60, 56, 8, 28, 4, W) + C(64, 44, 5.5, W)

def g_warn(T, c):
    return P("M64 34 L96 90 H32 Z", W, None, 0) + R(61, 54, 6, 20, 3, c[1]) + C(64, 82, 3.6, c[1])

def g_error(T, c):
    return P("M44 44 L84 84 M84 44 L44 84", "none", W, 9)

def g_question(T, c):
    return P("M48 52 Q48 36 64 36 Q80 36 80 50 Q80 60 68 64 Q64 66 64 72", "none", W, 7) + C(64, 86, 5, W)

# --- places glyphs
def folder_base(T, c, front_over=""):
    return (P("M28 46 Q28 38 36 38 H54 L62 46 H92 Q100 46 100 54 V88 Q100 96 92 96 H36 Q28 96 28 88 Z", c[1]) +
            R(28, 56, 72, 40, 9, c[0]) + R(28, 56, 72, 6, 3, "#fff", .32) + front_over)

FOLDER = ("#F8D77C", "#EBB550")

def f_plain(T, c): return folder_base(T, FOLDER)
def f_docs(T, c): return folder_base(T, FOLDER, R(52, 66, 24, 22, 4, W, .9) + R(57, 72, 14, 3, 1.5, FOLDER[1]) + R(57, 79, 10, 3, 1.5, FOLDER[1]))
def f_down(T, c): return folder_base(T, FOLDER, P("M64 66 V84 M55 76 L64 85 L73 76", "none", W, 5))
def f_music(T, c): return folder_base(T, FOLDER, P("M60 84 V68 L74 65 V80", "none", W, 4) + C(57, 85, 4.5, W) + C(71, 82, 4.5, W))
def f_pics(T, c): return folder_base(T, FOLDER, R(51, 65, 26, 21, 4, W, .95) + poly("54,83 61,74 66,80 70,76 75,83", FOLDER[1]))
def f_vid(T, c): return folder_base(T, FOLDER, R(50, 65, 28, 21, 5, W, .95) + poly("61,70 61,81 71,75.5", FOLDER[1]))
def f_tpl(T, c): return folder_base(T, FOLDER, R(52, 65, 24, 22, 4, "none", 1, f'stroke="#fff" stroke-width="3.5" stroke-dasharray="5 4"'))
def f_pub(T, c): return folder_base(T, FOLDER, P("M52 80 A12 12 0 0 1 76 80 M58 84 A6 6 0 0 1 70 84", "none", W, 4) + C(64, 88, 2.6, W))
def f_remote(T, c): return folder_base(T, FOLDER, C(64, 76, 11, "none", 1, 'stroke="#fff" stroke-width="3.6"') + P("M53 76 H75 M64 65 Q58 76 64 87 M64 65 Q70 76 64 87", "none", W, 3))
def f_saved(T, c): return folder_base(T, FOLDER, C(62, 74, 8, "none", 1, 'stroke="#fff" stroke-width="4"') + P("M68 80 L76 88", "none", W, 4.5))
def f_star(T, c): return folder_base(T, FOLDER, poly("64,64 68,73 78,74 70,80 73,90 64,84 55,90 58,80 50,74 60,73", W, .95))
def f_home(T, c):
    return P("M30 64 L64 34 L98 64", "none", c[1], 9) + R(40, 62, 48, 34, 8, c[0]) + R(56, 76, 16, 20, 4, W, .9)
def f_desktop(T, c): return g_monitor(T, c)
def f_trash(T, c):
    return R(36, 40, 56, 9, 4.5, W) + R(54, 33, 20, 9, 4, W) + P("M40 54 H88 L84 92 Q83.5 98 77 98 H51 Q44.5 98 44 92 Z", W) + R(54, 62, 4.5, 26, 2.2, c[1], .8) + R(69.5, 62, 4.5, 26, 2.2, c[1], .8)
def f_trashfull(T, c):
    return f_trash(T, c) + R(46, 30, 12, 12, 3, W, .8, 'transform="rotate(-18 52 36)"') + R(66, 28, 14, 10, 3, W, .8, 'transform="rotate(14 72 33)"')

# --- mimetype glyphs on pale tile
def mt_page(col, inner):
    return (P("M42 28 H72 L90 46 V90 Q90 98 82 98 H42 Q34 98 34 90 V36 Q34 28 42 28Z", col) + P("M72 28 L90 46 H80 Q72 46 72 38Z", "#fff", o=.45) + inner)

def m_text(T, c): return mt_page("#9AA7C9", R(43, 56, 38, 4.5, 2, W, .95) + R(43, 66, 38, 4.5, 2, W, .95) + R(43, 76, 26, 4.5, 2, W, .95))
def m_script(T, c): return mt_page("#7DB4D6", P("M52 60 L44 70 L52 80 M72 60 L80 70 L72 80", "none", W, 4.5))
def m_html(T, c): return mt_page("#F2A58A", C(62, 70, 12, "none", 1, 'stroke="#fff" stroke-width="3.5"') + P("M50 70 H74 M62 58 Q56 70 62 82 M62 58 Q68 70 62 82", "none", W, 2.6))
def m_exec(T, c): return mt_page("#8F95AD", P("M46 60 L58 70 L46 80", "none", W, 4.8) + R(62, 78, 16, 4.5, 2.2, W))
def m_lib(T, c): return mt_page("#9AA0C0", R(44, 58, 14, 14, 3, W, .95) + R(62, 58, 14, 14, 3, W, .8) + R(44, 76, 14, 14, 3, W, .8) + R(62, 76, 14, 14, 3, W, .95))
def m_generic(T, c): return mt_page("#AAB3CC", R(46, 62, 30, 4.5, 2, W, .9) + R(46, 72, 20, 4.5, 2, W, .9))
def m_addon(T, c): return mt_page("#B6A0D6", g_puzzle(T, c).replace("36,48", "36,48") and (R(44, 62, 24, 24, 5, W) + C(56, 60, 6, W) + C(70, 74, 6, W)))
def m_firmware(T, c): return mt_page("#7FB9A8", R(46, 58, 28, 28, 5, W) + "".join(R(50 + i * 8, 52, 3, 6, 1.5, W) + R(50 + i * 8, 86, 3, 6, 1.5, W) for i in range(3)))
def m_cert(T, c): return mt_page("#E5A04C", C(62, 66, 11, W) + poly("54,74 50,92 62,86 74,92 70,74", W, .9))
def m_audio(T, c): return mt_page("#C79BDB", P("M56 80 V58 L74 54 V76", "none", W, 4.5) + C(52, 81, 6, W) + C(70, 77, 6, W))
def m_video(T, c): return mt_page("#E88CA3", R(42, 58, 38, 28, 6, W) + poly("56,64 56,80 69,72", "#E88CA3"))
def m_image(T, c): return mt_page("#7CC4B0", C(70, 60, 5, W) + poly("42,90 56,70 65,82 71,75 84,90", W))
def m_font(T, c): return mt_page("#8E99E0", P("M46 88 L60 52 L74 88 M51 76 H69", "none", W, 5))
def m_pkg(T, c): return mt_page("#D4B08C", R(44, 56, 36, 30, 5, W) + R(59, 56, 6, 30, 0, "#D4B08C", .7) + R(44, 66, 36, 4, 0, "#D4B08C", .5))
def m_zip(T, c): return mt_page("#D4B08C", "".join(R(59 if i % 2 else 52, 38 + i * 8, 8, 5, 1.5, W) for i in range(5)) + R(54, 76, 16, 14, 4, W))
def m_repo(T, c): return m_pkg(T, c)
def m_model(T, c): return mt_page("#8FB6E8", poly("62,56 80,66 80,84 62,94 44,84 44,66", W) + P("M44 66 L62 76 L80 66 M62 76 V94", "none", "#8FB6E8", 2.8))
def m_pdf(T, c): return mt_page("#E5707E", P("M46 84 Q60 48 66 64 Q70 78 46 84Z", "none", W, 3.4) + R(44, 84, 30, 0.1, 0, W))
def m_doc(T, c): return mt_page(J["sora"][1], "".join(R(44, 56 + i * 9, 34 - (i == 2) * 12, 4.5, 2, W, .95) for i in range(3)) + R(44, 83, 20, 4.5, 2, W, .95))
def m_sheet(T, c): return mt_page(J["matcha"][1], "".join(R(44 + k * 13, 56 + r * 11, 11, 8, 2, W, .95) for r in range(3) for k in range(3)))
def m_pres(T, c): return mt_page(J["daidai"][1], R(43, 58, 38, 26, 4, W) + poly("57,65 57,79 69,72", J["daidai"][1]))
def m_drawing(T, c): return mt_page(J["ume"][1], C(52, 64, 5, W) + poly("42,90 56,72 64,82 72,74 84,90", W))
def m_addr(T, c): return mt_page(J["fuji"][1], C(62, 62, 9, W) + P("M46 90 Q46 74 62 74 Q78 74 78 90 Z", W))
def m_dir(T, c): return folder_base(T, FOLDER)
def m_symlink(T, c): return folder_base(T, FOLDER, P("M52 82 L72 66 M62 66 H72 V76", "none", W, 5))
def m_json(T, c): return mt_page("#9AC0A0", P("M54 58 Q46 58 46 66 V70 Q46 74 42 74 Q46 74 46 78 V82 Q46 90 54 90 M72 58 Q80 58 80 66 V70 Q80 74 84 74 Q80 74 80 78 V82 Q80 90 72 90", "none", W, 3.5).replace("M54", "M54"))
def m_xcf(T, c): return mt_page(J["cha"][1], C(62, 80, 8, W) + C(51, 70, 4, W) + C(60, 64, 4.4, W) + C(68, 64, 4.4, W) + C(76, 70, 4, W))
def m_svg(T, c): return mt_page(J["sumi"][1], P("M62 56 L72 74 Q72 80 67 83 L62 94 L57 83 Q52 80 52 74 Z", W))
def m_krita(T, c): return mt_page(J["ume"][1], G(R(60, 54, 6, 24, 3, W) + P("M60 78 Q63 92 66 78Z", W), "rotate(35 63 70)"))



# =====================================================================
#     v2: FILE-SYSTEM ICON REDESIGN (folders, file types, archives, drives)
# =====================================================================
def folder_base(T, c, front_over="", open_=False):
    hi = mix(c[0], "#FFFFFF", .35); lo = c[1]
    defs = (f'<defs><linearGradient id="fgF" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{hi}"/><stop offset="1" stop-color="{c[0]}"/></linearGradient>'
            f'<linearGradient id="fgB" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{mix(lo, "#FFFFFF", .1)}"/><stop offset="1" stop-color="{mix(lo, "#000000", .12)}"/></linearGradient></defs>')
    back = P("M28 46 Q28 38 36 38 H54 L62 46 H92 Q100 46 100 54 V88 Q100 96 92 96 H36 Q28 96 28 88 Z", "url(#fgB)")
    paper = (R(36, 47, 54, 30, 4, "#FFFFFF", .95, 'transform="rotate(-3 63 62)"') + R(40, 43, 50, 30, 4, "#F1F4FB", .95, 'transform="rotate(2 65 58)"')
             + R(46, 51, 24, 3, 1.5, "#B7C0D8", .8) + R(46, 58, 32, 3, 1.5, "#B7C0D8", .6))
    if open_:
        front = P("M24 62 Q24 56 31 56 H97 Q104 56 104 62 L98 90 Q96 98 89 98 H36 Q29 98 27 90 Z", "url(#fgF)")
        gloss = R(26, 58, 76, 5, 2.5, "#fff", .35)
    else:
        front = R(28, 56, 72, 40, 9, "url(#fgF)")
        gloss = R(30, 57.5, 68, 4.5, 2.2, "#fff", .45)
    edge = R(28, 91, 72, 5, 2.5, "#000", .06, 'clip-path="inset(0)"') if False else ""
    return defs + back + paper + front + gloss + front_over

FOLDER = ("#F8D77C", "#EBB550")

def f_open(T, c): return folder_base(T, FOLDER, "", True)
def f_recent(T, c): return folder_base(T, FOLDER, C(64, 77, 11, "none", 1, 'stroke="#fff" stroke-width="3.8"') + P("M64 70 V77 L70 81", "none", W, 3.8))

def g_files(T, c):
    return folder_base(T, FOLDER, R(48, 67, 32, 4.5, 2.2, W, .95) + R(48, 76, 32, 4.5, 2.2, W, .95) + R(48, 85, 20, 4.5, 2.2, W, .95))

def g_archive(T, c):
    col = c[1]
    s = R(30, 36, 68, 22, 8, W) + R(36, 56, 56, 44, 9, W, .96)
    for i in range(8):
        s += R(60.5 if i % 2 == 0 else 65, 38 + i * 5.2, 3.5, 3.2, 1.2, col, .9)
    s += R(57, 78, 14, 16, 5, col) + C(64, 87, 3, W) + R(60, 74, 8, 6, 2, col)
    return s

# ---- file-type pages: white sheet + coloured type badge
def page2(T, col, badge, zipper=False):
    dk = T["dark"]
    p1, p2 = ("#FFFFFF", "#E9EEF8") if not dk else ("#8190B8", "#66739C")
    top, bot = mix(col, "#FFFFFF", .2), col
    defs = (f'<defs><linearGradient id="pgF" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{p1}"/><stop offset="1" stop-color="{p2}"/></linearGradient>'
            f'<linearGradient id="bdg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient></defs>')
    page = P("M42 24 H70 L90 44 V96 Q90 104 82 104 H46 Q38 104 38 96 V30 Q38 24 42 24Z", "url(#pgF)", T["inkl"], 1.2, .95 if False else 1, 'stroke-opacity=".35"')
    fold = P("M70 24 L90 44 H78 Q70 44 70 36Z", col, o=.55)
    deco = ""
    if zipper:
        for i in range(8):
            deco += R(61 if i % 2 == 0 else 65, 26 + i * 4.6, 3.6, 2.8, 1, col, .95)
    else:
        deco += R(46, 36, 16, 3.6, 1.8, T["inkl"], .45) + R(46, 44, 24, 3.6, 1.8, T["inkl"], .35)
    bd = R(33, 62, 62, 34, 12, "url(#bdg)") + R(34, 63, 60, 32, 11, "none", 1, 'stroke="#fff" stroke-opacity=".35" stroke-width="1"')
    return defs + page + fold + deco + bd + G(badge, "translate(64 79)")

def mkm(col, fn, zipper=False):
    def g(T, c): return page2(T, col, fn(col), zipper)
    return g

LINES = lambda col: R(-14, -9, 28, 4.5, 2.2, W) + R(-14, -1, 28, 4.5, 2.2, W) + R(-14, 7, 17, 4.5, 2.2, W)
m_text = mkm("#8C9BC8", LINES)
m_script = mkm("#6FAFD6", lambda col: P("M-8 -9 L-17 0 L-8 9 M8 -9 L17 0 L8 9 M3 -12 L-3 12", "none", W, 4))
m_html = mkm("#F2A58A", lambda col: C(0, 0, 12, "none", 1, 'stroke="#fff" stroke-width="3.5"') + P("M-12 0 H12 M0 -12 Q-8 0 0 12 M0 -12 Q8 0 0 12", "none", W, 2.6))
m_exec = mkm("#8F95AD", lambda col: P("M-14 -9 L-4 0 L-14 9", "none", W, 4.8) + R(2, 5, 14, 4.5, 2.2, W))
m_lib = mkm("#9AA0C0", lambda col: R(-13, -11, 12, 10, 3, W) + R(1, -11, 12, 10, 3, W, .8) + R(-13, 1, 12, 10, 3, W, .8) + R(1, 1, 12, 10, 3, W))
m_generic = mkm("#9AA6C4", lambda col: R(-13, -6, 26, 4.5, 2.2, W) + R(-13, 3, 16, 4.5, 2.2, W))
m_addon = mkm("#B6A0D6", lambda col: R(-12, -4, 20, 16, 4, W) + C(-2, -6, 5, W) + C(10, 4, 5, W))
m_firmware = mkm("#7FB9A8", lambda col: R(-9, -9, 18, 18, 4, W) + "".join(R(-1.5 + i * 6, -14, 3, 5, 1.5, W) + R(-1.5 + i * 6, 9, 3, 5, 1.5, W) for i in (-1, 0, 1)))
m_cert = mkm("#E5A04C", lambda col: C(0, -3, 9, W) + poly("-6,4 -10,14 0,10 10,14 6,4", W, .92))
m_audio = mkm("#C79BDB", lambda col: P("M-4 8 V-9 L10 -12 V5", "none", W, 4) + C(-8, 9, 5, W) + C(6, 6, 5, W))
m_video = mkm("#E88CA3", lambda col: R(-16, -10, 32, 20, 6, W) + poly("-4,-5 -4,5 6,0", col))
m_image = mkm("#6FC0AB", lambda col: C(8, -5, 4, W) + poly("-16,11 -6,-4 1,5 6,0 16,11", W))
m_font = mkm("#8E99E0", lambda col: P("M-11 11 L0 -11 L11 11 M-6 3 H6", "none", W, 4.6))
m_pkg = mkm("#D4A878", lambda col: R(-13, -10, 26, 22, 4, W) + R(-2.5, -10, 5, 22, 0, col, .55) + R(-13, -3, 26, 3, 0, col, .4))
m_zip = mkm("#C99A6A", lambda col: R(-15, -11, 30, 9, 3.5, W) + R(-12, -1, 24, 12, 3.5, W) + R(-4, 3, 8, 3.5, 1.7, col), True)
m_repo = m_pkg
m_model = mkm("#8FB6E8", lambda col: poly("0,-12 13,-5 13,8 0,14 -13,8 -13,-5", W) + P("M-13 -5 L0 2 L13 -5 M0 2 V14", "none", col, 2.5))
m_pdf = mkm("#E5707E", lambda col: P("M-12 8 Q-5 -14 0 -3 Q5 10 -12 8Z", "none", W, 3.2) + R(-13, 11, 26, 3, 1.5, W, .9))
m_doc = mkm(J["sora"][1], LINES)
m_sheet = mkm(J["matcha"][1], lambda col: "".join(R(-15 + k * 10.5, -9 + r * 10, 9, 8, 2, W) for r in range(2) for k in range(3)))
m_pres = mkm(J["daidai"][1], lambda col: R(-14, -10, 28, 20, 5, W) + poly("-3,-5 -3,5 6,0", col))
m_drawing = mkm(J["ume"][1], lambda col: C(-6, -5, 5, W) + poly("-15,11 -4,-1 3,6 8,1 15,11", W))
m_addr = mkm(J["fuji"][1], lambda col: C(0, -5, 6, W) + P("M-12 12 Q-12 2 0 2 Q12 2 12 12Z", W))
m_json = mkm("#8DBB98", lambda col: P("M-5 -10 Q-12 -10 -12 -3 V-2 Q-12 0 -15 0 Q-12 0 -12 2 V3 Q-12 10 -5 10 M5 -10 Q12 -10 12 -3 V-2 Q12 0 15 0 Q12 0 12 2 V3 Q12 10 5 10", "none", W, 3.2))
m_xcf = mkm(J["cha"][1], lambda col: C(0, 5, 6, W) + C(-8, -1, 3.2, W) + C(-3, -7, 3.4, W) + C(3, -7, 3.4, W) + C(8, -1, 3.2, W))
m_svg = mkm(J["sumi"][1], lambda col: P("M0 -12 L9 4 Q9 8 5 10 L0 15 L-5 10 Q-9 8 -9 4Z", W))
m_krita = mkm(J["ume"][1], lambda col: G(R(-2.5, -12, 5, 18, 2.5, W) + P("M-2.5 6 Q0 14 2.5 6Z", W), "rotate(35)"))

# ---- devices
def g_drive(T, c):
    col = c[1]
    return (R(30, 46, 68, 42, 13, W) + C(50, 67, 13, "none", 1, f'stroke="{col}" stroke-width="3" stroke-opacity=".5"') + C(50, 67, 3.6, col) +
            R(72, 58, 16, 3.2, 1.6, col, .45) + R(72, 65, 16, 3.2, 1.6, col, .45) + C(86, 78, 3.2, "#7BD99A"))

def g_optical(T, c):
    return (C(64, 64, 33, W) + C(64, 64, 27, "none", 1, f'stroke="{c[1]}" stroke-width="1.6" stroke-opacity=".35"') +
            C(64, 64, 18, "none", 1, f'stroke="{c[1]}" stroke-width="1.6" stroke-opacity=".3"') + C(64, 64, 10, c[1], .5) + C(64, 64, 4, W) +
            P("M42 48 A26 26 0 0 1 60 38", "none", c[1], 3.2, .4))

def g_sd(T, c):
    s = P("M44 30 H74 L88 44 V92 Q88 98 82 98 H46 Q40 98 40 92 V36 Q40 30 46 30Z", W)
    for i in range(4):
        s += R(47 + i * 8, 36, 4.4, 14, 2, c[1], .75)
    return s + R(50, 70, 28, 18, 4, c[1], .25)

def g_netdrive(T, c):
    return g_drive(T, c) + C(86, 40, 11, W) + P("M75 40 H97 M86 29 Q80 40 86 51 M86 29 Q92 40 86 51", "none", c[1], 2.4)

# ---- emblems (small badges on files)
def g_star(T, c): return poly("64,34 72,54 94,56 77,70 83,92 64,80 45,92 51,70 34,56 56,54", W)
def g_excl(T, c): return R(59, 34, 10, 38, 5, W) + C(64, 86, 6.2, W)
def g_plus(T, c): return P("M64 38 V90 M38 64 H90", "none", W, 11)
def g_down(T, c): return P("M64 36 V80 M44 62 L64 84 L84 62", "none", W, 10)
def g_arrow(T, c): return P("M42 86 L86 42 M56 42 H86 V72", "none", W, 10)
def g_noentry(T, c): return C(64, 64, 28, "none", 1, f'stroke="{W}" stroke-width="9"') + P("M44 44 L84 84", "none", W, 9)

# =====================================================================
#                           ICON REGISTRY
# =====================================================================
# (category, [names], kind, colour, glyph)
A = "apps"; M = "mimetypes"; PL = "places"; D = "devices"; S = "status"
REG = []
def add(cat, names, kind, col, glyph, flat=False):
    REG.append((cat, names if isinstance(names, list) else [names], kind, col, glyph, flat))

# ---- default apps
add(A, ["librewolf", "io.gitlab.librewolf-community", "librewolf-default"], "color", J["asagi"], g_librewolf)
add(A, ["keepassxc", "org.keepassxc.KeePassXC", "keepassxc-dark", "keepassxc-locked", "keepassxc-unlocked"], "color", J["wakatake"], g_keepass)
add(A, ["libreoffice-writer", "libreoffice-main", "x-office-document-app"], "color", J["sora"], g_writer)
add(A, ["libreoffice-calc"], "color", J["matcha"], g_calc_sheet)
add(A, ["libreoffice-impress"], "color", J["daidai"], g_impress)
add(A, ["libreoffice-draw"], "color", J["kincha"], g_draw)
add(A, ["libreoffice-base"], "color", J["ume"], g_base)
add(A, ["libreoffice-math"], "color", J["shu"], g_math)
add(A, ["libreoffice-startcenter"], "color", J["nezumi"], g_startcenter)
add(A, ["krita", "org.kde.krita"], "color", J["sakura"], g_krita)
add(A, ["org.gnome.Calculator", "gnome-calculator", "accessories-calculator"], "pale", None, g_calculator)
add(A, ["org.gnome.Nautilus", "nautilus", "system-file-manager", "org.gnome.Files"], "pale", None, g_files)
add(A, ["org.gnome.TextEditor", "org.gnome.gedit", "accessories-text-editor", "gedit"], "pale", None, g_texteditor)
add(A, ["org.gnome.Settings", "gnome-control-center", "preferences-system", "preferences-desktop"], "color", J["nezumi"], g_settings)
# ---- optional apps
add(A, ["gimp", "org.gimp.GIMP", "gimp-2.10"], "color", J["cha"], g_gimp)
add(A, ["org.inkscape.Inkscape", "inkscape"], "color", J["sumi"], g_inkscape)
add(A, ["vlc", "org.videolan.VLC"], "color", J["daidai"], g_vlc)
add(A, ["com.obsproject.Studio", "obs", "obs-studio"], "color", J["sumi"], g_obs)
add(A, ["thunderbird", "org.mozilla.Thunderbird", "mozilla-thunderbird"], "color", J["fuji"], g_thunderbird)
# ---- GNOME core (keep list from the user)
add(A, ["org.gnome.Shell", "gnome-shell", "org.gnome.Shell.Extensions"], "color", J["fuji"], g_shell)
add(A, ["gdm", "gdm-setup", "gdm-password", "system-lock-screen", "preferences-system-privacy"], "color", J["ume"], g_lock)
add(A, ["gnome-keyring", "org.gnome.keyring", "org.gnome.seahorse.Application", "seahorse", "preferences-desktop-keyboard-shortcuts-keyring", "dialog-password"], "color", J["kincha"], g_key)
add(A, ["network-manager", "nm-device-wired", "nm-connection-editor", "preferences-system-network", "network-wired", "org.gnome.Settings-network"], "color", J["asagi"], g_network)
# ---- other GNOME apps found in the archive's Applications folder
add(A, ["org.gnome.Terminal", "utilities-terminal", "gnome-terminal", "mini.xterm", "xterm", "debian-xterm"], "pale", None, g_terminal)
add(A, ["org.gnome.Software", "system-software-install", "gnome-software"], "color", J["sora"], g_software)
add(A, ["org.gnome.Calendar", "x-office-calendar", "evolution-calendar"], "pale", None, g_calendar)
add(A, ["org.gnome.Loupe", "org.gnome.eog", "eog", "image-viewer", "org.gnome.Shotwell", "shotwell"], "color", J["sakura"], g_loupe)
add(A, ["org.gnome.Evince", "evince", "document-print-preview", "org.gnome.Papers", "org.gnome.Evince-previewer"], "color", J["shu"], g_evince)
add(A, ["org.gnome.Music", "multimedia-audio-player", "rhythmbox", "org.gnome.Rhythmbox3"], "color", J["ume"], g_music)
add(A, ["org.gnome.Totem", "totem", "multimedia-video-player", "org.gnome.Showtime"], "color", J["sumi"], g_video)
add(A, ["org.gnome.Weather"], "color", J["asagi"], g_weather)
add(A, ["org.gnome.clocks", "org.gnome.Clocks", "appointment-soon"], "color", J["kon"], g_clocks)
add(A, ["org.gnome.Characters"], "color", J["wakatake"], g_characters)
add(A, ["org.gnome.Maps", "gnome-maps"], "color", J["matcha"], g_maps)
add(A, ["org.gnome.Contacts", "x-office-address-book", "evolution-contacts"], "color", J["fuji"], g_contacts)
add(A, ["org.gnome.DiskUtility", "gnome-disks", "drive-harddisk-system-app"], "color", J["nezumi"], g_disk)
add(A, ["org.gnome.FileRoller", "file-roller", "engrampa"], "color", J["cha"], g_archive)
add(A, ["org.gnome.Logs", "utilities-system-logs"], "color", J["kon"], g_logs)
add(A, ["org.gnome.SystemMonitor", "utilities-system-monitor", "gnome-system-monitor"], "color", J["matcha"], g_sysmon)
add(A, ["org.gnome.baobab", "baobab", "utilities-disk-usage"], "color", J["daidai"], g_baobab)
add(A, ["org.gnome.tweaks", "org.gnome.Tweaks", "gnome-tweaks", "preferences-tweaks"], "color", J["sora"], g_tweaks)
add(A, ["org.gnome.Boxes", "gnome-boxes"], "color", J["sora"], g_boxes)
add(A, ["org.gnome.Connections", "preferences-desktop-remote-desktop"], "color", J["asagi"], g_connections)
add(A, ["org.gnome.font-viewer", "preferences-desktop-font", "gnome-font-viewer"], "color", J["sakura"], g_fontviewer)
add(A, ["org.gnome.Extensions", "org.gnome.Shell.Extensions.app", "extension"], "color", J["fuji"], g_puzzle)
add(A, ["org.gnome.Cheese", "camera-photo", "org.gnome.Snapshot", "camera-web"], "color", J["nezumi"], g_camera)
add(A, ["yelp", "help-browser", "help-contents", "org.gnome.Yelp"], "color", J["sora"], g_info)
add(A, ["simple-scan", "org.gnome.SimpleScan", "scanner"], "color", J["wakatake"], g_scanner)
add(A, ["preferences-desktop-printer", "printer", "document-print"], "color", J["nezumi"], g_print)
add(A, ["start-here", "distributor-logo", "limeless", "limeless-logo", "debian-logo", "start-here-gnome"], "pale", None, lambda T, c: g_limeless(T, J["matcha"]).replace(W, J["matcha"][0]))
add(A, ["avatar-default", "user-info", "stock_person"], "color", J["fuji"], g_person)
add(A, ["preferences-desktop-theme", "preferences-desktop-wallpaper", "applications-graphics"], "color", J["sakura"], g_krita)

# ---- places
for names, fn in (
    (["folder", "inode-directory", "folder-open", "folder-new"], f_plain),
    (["folder-documents"], f_docs), (["folder-download"], f_down), (["folder-music"], f_music),
    (["folder-pictures"], f_pics), (["folder-videos"], f_vid), (["folder-templates"], f_tpl),
    (["folder-publicshare"], f_pub), (["folder-remote", "network-server", "network-workgroup", "network-workgroup-folder"], f_remote),
    (["folder-saved-search"], f_saved), (["folder-bookmarks", "user-bookmarks", "bookmark-new"], f_star),
    (["folder-drag-accept"], f_down), (["inode-symlink"], m_symlink)):
    add(PL, names, "pale", None, fn)
add(PL, ["user-home", "go-home"], "pale", None, lambda T, c: f_home(T, FOLDER))
add(PL, ["user-desktop"], "color", J["asagi"], f_desktop)
add(PL, ["user-trash", "edit-delete-trash"], "color", J["nezumi"], f_trash)
add(PL, ["user-trash-full"], "color", J["nezumi"], f_trashfull)

# ---- mimetypes (pale tile + coloured page)
def mt(names, fn): add(M, names, "pale", None, fn)
mt(["text-x-generic", "text-plain", "text-x-log", "text-markdown", "text-x-markdown", "text-csv", "text-x-readme", "text-x-changelog", "text-x-copying", "text-x-authors", "text-x-install", "text-x-tex", "application-rtf", "text-rtf"], m_text)
mt(["text-x-script", "application-x-shellscript", "text-x-python", "text-x-csrc", "text-x-chdr", "text-x-c++src", "text-x-java", "text-x-javascript", "application-javascript", "text-css", "text-x-sh", "text-x-makefile", "application-x-perl", "application-x-ruby", "text-x-preview", "application-xml", "text-xml", "text-x-go", "text-x-rust", "application-x-php"], m_script)
mt(["text-html", "application-xhtml+xml", "application-x-mswinurl", "text-x-uri", "x-scheme-handler-http"], m_html)
mt(["application-x-executable", "application-x-msdos-program", "application-x-ms-dos-executable", "application-x-desktop", "application-vnd.appimage", "application-x-appimage", "application-x-flatpak", "application-x-flatpakref"], m_exec)
mt(["application-x-sharedlib", "application-x-object", "application-x-core"], m_lib)
mt(["application-x-generic", "unknown", "application-octet-stream", "application-x-theme", "application-x-cd-image", "application-x-iso9660-image", "application-x-raw-disk-image"], m_generic)
mt(["application-x-addon", "application-x-extension"], m_addon)
mt(["application-x-firmware", "application-x-bios-rom"], m_firmware)
mt(["application-certificate", "application-pgp-keys", "application-x-x509-ca-cert", "application-pkcs12", "application-pgp-signature", "application-x-pem-file"], m_cert)
mt(["audio-x-generic", "audio-mpeg", "audio-x-wav", "audio-flac", "audio-x-flac", "audio-ogg", "audio-x-vorbis+ogg", "audio-mp4", "audio-x-opus+ogg", "audio-x-mp3", "audio-aac", "audio-x-ms-wma", "audio-x-midi", "audio-x-mpegurl"], m_audio)
mt(["video-x-generic", "video-mp4", "video-x-matroska", "video-webm", "video-quicktime", "video-x-msvideo", "video-mpeg", "video-ogg", "video-x-ogm+ogg", "video-x-flv"], m_video)
mt(["image-x-generic", "image-png", "image-jpeg", "image-gif", "image-webp", "image-bmp", "image-tiff", "image-heif", "image-avif", "image-x-icon", "image-vnd.microsoft.icon", "image-x-eps"], m_image)
mt(["font-x-generic", "font-ttf", "font-otf", "font-woff", "font-woff2", "application-x-font-ttf", "application-x-font-otf", "application-x-font-type1", "font-sfnt", "application-vnd.ms-fontobject"], m_font)
mt(["package-x-generic", "application-x-deb", "application-vnd.debian.binary-package", "application-x-rpm", "application-x-redhat-package-manager", "application-vnd.snap", "application-x-java-archive", "application-java-archive", "application-x-ms-installer"], m_pkg)
mt(["application-zip", "application-x-zip", "application-x-zip-compressed", "application-x-tar", "application-x-compressed-tar", "application-x-bzip-compressed-tar", "application-x-xz-compressed-tar", "application-x-7z-compressed", "application-vnd.rar", "application-x-rar", "application-gzip", "application-x-gzip", "application-x-bzip", "application-x-bzip2", "application-x-xz", "application-x-archive", "application-x-lzma", "application-zstd", "application-x-zstd", "application-x-cpio", "application-x-lha", "application-x-compress", "application-x-lzip", "application-x-tarz", "application-x-zstd-compressed-tar"], m_zip)
mt(["x-package-repository", "application-x-sourcepackage"], m_repo)
mt(["model", "model-stl", "model-obj", "model-gltf-binary", "application-x-blender", "application-sla"], m_model)
mt(["application-pdf", "application-x-pdf", "application-postscript", "application-x-bzpdf", "application-x-gzpdf", "application-x-xzpdf", "application-illustrator", "application-epub+zip", "application-x-mobipocket-ebook", "application-vnd.comicbook+zip", "application-x-cbz", "application-x-cbr"], m_pdf)
mt(["x-office-document", "x-office-document-template", "application-msword", "application-vnd.ms-word", "application-vnd.oasis.opendocument.text", "application-vnd.oasis.opendocument.text-template", "application-vnd.oasis.opendocument.text-master", "application-vnd.openxmlformats-officedocument.wordprocessingml.document", "application-vnd.openxmlformats-officedocument.wordprocessingml.template", "application-vnd.sun.xml.writer", "application-wps-office.doc", "application-wps-office.docx"], m_doc)
mt(["x-office-spreadsheet", "x-office-spreadsheet-template", "application-vnd.ms-excel", "application-vnd.oasis.opendocument.spreadsheet", "application-vnd.oasis.opendocument.spreadsheet-template", "application-vnd.openxmlformats-officedocument.spreadsheetml.sheet", "application-vnd.openxmlformats-officedocument.spreadsheetml.template", "application-vnd.sun.xml.calc", "application-x-gnumeric"], m_sheet)
mt(["x-office-presentation", "x-office-presentation-template", "application-vnd.ms-powerpoint", "application-vnd.oasis.opendocument.presentation", "application-vnd.oasis.opendocument.presentation-template", "application-vnd.openxmlformats-officedocument.presentationml.presentation", "application-vnd.openxmlformats-officedocument.presentationml.slideshow", "application-vnd.sun.xml.impress"], m_pres)
mt(["x-office-drawing", "x-office-drawing-template", "application-vnd.oasis.opendocument.graphics", "application-vnd.oasis.opendocument.graphics-template", "application-vnd.sun.xml.draw", "application-vnd.visio"], m_drawing)
mt(["x-office-addressbook", "text-vcard", "text-x-vcard"], m_addr)
mt(["application-json", "application-x-yaml", "text-x-yaml", "text-x-toml", "application-x-ndjson"], m_json)
mt(["image-x-xcf", "image-x-compressed-xcf"], m_xcf)
mt(["image-svg+xml", "image-svg+xml-compressed"], m_svg)
mt(["application-x-krita", "image-openraster", "image-x-psd", "image-vnd.adobe.photoshop"], m_krita)

# ---- devices
def dv(names, col, fn): add(D, names, "color", col, fn)
dv(["drive-harddisk", "drive-harddisk-system", "drive-multidisk", "drive-harddisk-solidstate", "drive-harddisk-usb", "drive-harddisk-ieee1394"], J["nezumi"], g_drive)
dv(["drive-removable-media", "media-removable", "media-flash", "drive-removable-media-usb"], J["nezumi"], g_usb)
dv(["drive-optical", "media-optical", "media-optical-cd-audio", "media-optical-dvd", "media-optical-bd"], J["sumi"], g_optical)
dv(["computer", "video-display", "computer-laptop", "display"], J["asagi"], g_monitor)
dv(["printer", "printer-network"], J["nezumi"], g_print)
dv(["input-keyboard", "keyboard"], J["fuji"], g_keyboard)
dv(["input-mouse", "mouse"], J["fuji"], g_mouse)
dv(["input-gaming", "input-gamepad"], J["ume"], g_gamepad)
dv(["input-tablet", "phone", "smartphone", "multimedia-player", "ebook-reader"], J["sora"], g_phone)
dv(["audio-headphones", "audio-headset", "audio-card"], J["sakura"], g_headphones)
dv(["microphone", "audio-input-microphone"], J["shu"], g_mic)
dv(["scanner"], J["wakatake"], g_scanner)
dv(["camera-web", "camera-photo", "camera-video"], J["nezumi"], g_camera)

# ---- status / dialogs
add(S, ["dialog-information", "dialog-info"], "color", J["sora"], g_info)
add(S, ["dialog-warning", "emblem-important"], "color", J["kincha"], g_warn)
add(S, ["dialog-error", "dialog-stop"], "color", J["shu"], g_error)
add(S, ["dialog-question"], "color", J["fuji"], g_question)


EM = "emblems"
add(PL, ["folder-open"], "pale", None, f_open)
add(PL, ["folder-recent", "document-open-recent", "folder-visiting"], "pale", None, f_recent)
dv(["media-memory-sd", "media-flash-sd", "media-flash-sd-mmc", "media-sd", "drive-removable-media-sd", "media-memory"], J["nezumi"], g_sd)
dv(["drive-network", "network-server-drive", "drive-harddisk-network"], J["asagi"], g_netdrive)
def emb(names, col, glyph): add(EM, names, "color", col, glyph, True)
emb(["emblem-readonly"], J["nezumi"], g_lock)
emb(["emblem-shared", "emblem-people"], J["sora"], g_network)
emb(["emblem-symbolic-link", "emblem-link"], J["fuji"], g_arrow)
emb(["emblem-unreadable", "emblem-noread", "emblem-nowrite"], J["shu"], g_noentry)
emb(["emblem-favorite", "emblem-star", "emblem-new-favorite"], J["kincha"], g_star)
emb(["emblem-important"], J["daidai"], g_excl)
emb(["emblem-new", "emblem-added"], J["matcha"], g_plus)
emb(["emblem-downloads", "emblem-download"], J["sora"], g_down)
emb(["emblem-system", "emblem-default-system"], J["nezumi"], g_settings)
emb(["emblem-documents"], J["sakura"], lambda T, c: R(42, 34, 44, 60, 9, W) + R(50, 50, 28, 5, 2.5, c[1]) + R(50, 62, 28, 5, 2.5, c[1]) + R(50, 74, 18, 5, 2.5, c[1]))

# =====================================================================
#            SYSTEM TRAY / STATUS ICONS (coloured, flat tiles)
# =====================================================================
def _arc(r, a=50):
    dx, dy = r * math.sin(math.radians(a)), r * math.cos(math.radians(a))
    return f"M{64 - dx:.1f} {84 - dy:.1f} A{r} {r} 0 0 1 {64 + dx:.1f} {84 - dy:.1f}"

def mk_wifi(n, off=False):
    def g(T, c):
        s = ""
        for i, r in enumerate((16, 28, 40)):
            s += P(_arc(r), "none", W, 6.5, 1 if i < n else .28)
        s += C(64, 86, 4.8, W)
        if off:
            s += P("M36 36 L92 92", "none", c[1], 11) + P("M36 36 L92 92", "none", W, 5.5)
        return s
    return g

def g_bt(T, c):
    return P("M48 50 L80 78 L64 92 V36 L80 50 L48 78", "none", W, 7)

def mk_vol(waves, muted=False):
    def g(T, c):
        s = P("M36 56 H48 L63 43 V85 L48 72 H36 Z", W)
        if muted:
            return s + P("M74 54 L92 74 M92 54 L74 74", "none", W, 6.5)
        if waves >= 1: s += P("M72 55 Q80 64 72 73", "none", W, 6)
        if waves >= 2: s += P("M80 46 Q95 64 80 82", "none", W, 6)
        if waves >= 3: s += P("M88 38 Q110 64 88 90", "none", W, 5)
        return s
    return g

def mk_batt(level, charging=False, missing=False):
    def g(T, c):
        s = R(32, 46, 56, 36, 10, "none", 1, f'stroke="{W}" stroke-width="6"') + R(92, 57, 6, 14, 3, W)
        if missing:
            return s + P("M56 56 Q56 50 64 50 Q72 50 72 58 Q72 62 64 65 V69", "none", W, 5) + C(64, 76, 2.5, W)
        if level > 0:
            s += R(38, 52, max(6, 44 * level), 24, 5, W)
        if charging:
            s += poly("68,42 52,66 63,66 58,88 78,60 66,60", c[1]) + poly("68,42 52,66 63,66 58,88 78,60 66,60", "none", 0) if False else ""
            s += f'<polygon points="70,40 52,66 64,66 58,90 78,60 66,60" fill="{W}" stroke="{c[1]}" stroke-width="4" stroke-linejoin="round"/>'
        return s
    return g

def g_bright(T, c):
    s = C(64, 64, 13, W)
    for i in range(8):
        s += G(P("M64 34 V42", "none", W, 6), f"rotate({i * 45} 64 64)")
    return s

def g_moon(T, c):
    return P("M72 36 A28 28 0 1 0 94 74 A23 23 0 0 1 72 36Z", W)

def g_plane(T, c):
    return poly("64,30 71,56 97,72 97,79 71,72 69,88 77,94 77,98 64,95 51,98 51,94 59,88 57,72 31,79 31,72 57,56", W)

def g_bell(T, c):
    return P("M64 34 Q44 34 44 58 V70 L36 80 H92 L84 70 V58 Q84 34 64 34Z", W) + C(64, 90, 6.5, W)

def g_bell_off(T, c):
    return g_bell(T, c) + P("M38 38 L90 92", "none", c[1], 11) + P("M38 38 L90 92", "none", W, 5.5)

def g_power(T, c):
    return P("M47 47 A26 26 0 1 0 81 47", "none", W, 8) + P("M64 32 V62", "none", W, 8)

def g_restart(T, c):
    return P("M90 62 A26 26 0 1 1 78 40", "none", W, 8) + poly("76,28 96,40 76,52", W)

def g_logout(T, c):
    return P("M54 36 H40 V92 H54", "none", W, 7) + P("M56 64 H92 M80 50 L94 64 L80 78", "none", W, 7)

def mk_user(kind):
    def g(T, c):
        s = C(64, 64, 26, "none", 1, f'stroke="{W}" stroke-width="7"')
        if kind == "avail": s += P("M52 64 L61 73 L77 55", "none", W, 7)
        if kind == "away": s += P("M64 50 V64 L74 70", "none", W, 7)
        if kind == "busy": s += R(50, 60, 28, 8, 4, W)
        if kind == "off": s += P("M50 50 L78 78", "none", W, 7)
        return s
    return g

def g_record(T, c):
    return C(64, 64, 30, "none", 1, f'stroke="{W}" stroke-width="7"') + C(64, 64, 14, W)

def g_play(T, c): return poly("50,38 50,90 92,64", W)
def g_pause(T, c): return R(44, 40, 14, 48, 5, W) + R(70, 40, 14, 48, 5, W)
def g_stop(T, c): return R(42, 42, 44, 44, 9, W)
def g_next(T, c): return poly("38,40 38,88 74,64", W) + R(80, 40, 10, 48, 4, W)
def g_prev(T, c): return poly("90,40 90,88 54,64", W) + R(38, 40, 10, 48, 4, W)

def g_gauge(T, c):
    return P("M38 86 A32 32 0 1 1 90 86", "none", W, 7) + P("M64 70 L78 50", "none", W, 7) + C(64, 72, 6, W)

def g_bolt(T, c):
    return poly("72,32 44,70 62,70 54,96 84,56 66,56", W)

def g_leaf(T, c):
    return P("M38 90 Q34 46 92 38 Q94 92 44 92Z", W) + P("M44 86 Q62 62 80 50", "none", c[1], 4)

def g_sync(T, c):
    return (P("M88 56 A26 26 0 0 0 42 52", "none", W, 7) + poly("40,38 40,62 62,54", W) +
            P("M40 72 A26 26 0 0 0 86 76", "none", W, 7) + poly("88,90 88,66 66,74", W))

def g_check(T, c):
    return P("M42 66 L58 82 L88 46", "none", W, 10)

def g_micslash(T, c):
    return g_mic(T, c) + P("M36 36 L92 92", "none", c[1], 11) + P("M36 36 L92 92", "none", W, 5.5)

def g_vpn(T, c):
    return g_keepass(T, c)

def g_cap(T, c):
    return (P("M40 56 V42 Q40 38 44 38 H58 M70 38 H84 Q88 38 88 42 V56 M88 72 V86 Q88 90 84 90 H70 M58 90 H44 Q40 90 40 86 V72", "none", W, 7))

def tray(names, col, glyph):
    add(S, names, "color", col, glyph, True)

tray(["network-wireless-signal-excellent", "network-wireless", "network-wireless-connected", "network-wireless-signal-excellent-symbolic-color"], J["asagi"], mk_wifi(3))
tray(["network-wireless-signal-good"], J["asagi"], mk_wifi(2))
tray(["network-wireless-signal-ok"], J["asagi"], mk_wifi(1))
tray(["network-wireless-signal-weak", "network-wireless-signal-none", "network-wireless-acquiring"], J["kincha"], mk_wifi(0))
tray(["network-wireless-offline", "network-wireless-disabled", "network-wireless-hotspot-off"], J["nezumi"], mk_wifi(0, True))
tray(["network-wired", "network-wired-connected", "network-transmit-receive", "network-idle", "network-wired-activated"], J["wakatake"], g_network)
tray(["network-wired-disconnected", "network-offline", "network-error", "network-no-route"], J["nezumi"], lambda T, c: g_network(T, c) + P("M34 34 L94 94", "none", c[1], 11) + P("M34 34 L94 94", "none", W, 5.5))
tray(["network-vpn", "network-vpn-acquiring", "security-high"], J["wakatake"], g_vpn)
tray(["bluetooth-active", "bluetooth", "bluetooth-paired", "preferences-system-bluetooth", "blueman-tray", "blueman-active"], J["sora"], g_bt)
tray(["bluetooth-disabled", "bluetooth-offline", "blueman-disabled", "bluetooth-hardware-disabled"], J["nezumi"], lambda T, c: g_bt(T, c) + P("M36 36 L92 92", "none", c[1], 11) + P("M36 36 L92 92", "none", W, 5.5))
tray(["audio-volume-high", "audio-volume-overamplified", "audio-speakers"], J["fuji"], mk_vol(3))
tray(["audio-volume-medium"], J["fuji"], mk_vol(2))
tray(["audio-volume-low"], J["fuji"], mk_vol(1))
tray(["audio-volume-muted", "audio-volume-zero"], J["nezumi"], mk_vol(0, True))
tray(["microphone-sensitivity-high", "microphone-sensitivity-medium", "microphone-sensitivity-low", "audio-input-microphone-high", "audio-input-microphone-medium", "audio-input-microphone-low"], J["shu"], g_mic)
tray(["microphone-sensitivity-muted", "audio-input-microphone-muted"], J["nezumi"], g_micslash)
tray(["battery-full", "battery-level-100", "battery"], J["matcha"], mk_batt(1))
tray(["battery-good", "battery-level-70", "battery-level-80", "battery-level-60"], J["matcha"], mk_batt(.7))
tray(["battery-low", "battery-level-30", "battery-level-40", "battery-level-20"], J["kincha"], mk_batt(.35))
tray(["battery-caution", "battery-empty", "battery-level-10", "battery-level-0"], J["shu"], mk_batt(.12))
tray(["battery-full-charging", "battery-full-charged", "battery-level-100-charged", "battery-good-charging", "battery-low-charging", "battery-caution-charging", "battery-empty-charging", "battery-level-90-charging", "battery-level-50-charging", "battery-level-10-charging"], J["wakatake"], mk_batt(.8, True))
tray(["battery-missing", "battery-unknown"], J["nezumi"], mk_batt(0, False, True))
tray(["display-brightness", "display-brightness-high", "display-brightness-medium", "display-brightness-low", "brightness-display"], J["kincha"], g_bright)
tray(["night-light", "night-light-enabled", "weather-clear-night", "redshift"], J["kon"], g_moon)
tray(["airplane-mode", "airplane-mode-enabled", "flight-mode"], J["sora"], g_plane)
tray(["notification", "notification-new", "notification-active", "preferences-system-notifications", "org.gnome.Settings-notifications"], J["sakura"], g_bell)
tray(["notification-disabled", "notification-symbolic-disabled", "do-not-disturb", "notifications-disabled"], J["nezumi"], g_bell_off)
tray(["system-shutdown", "system-shutdown-panel", "gnome-shutdown", "application-exit", "exit"], J["shu"], g_power)
tray(["system-reboot", "system-restart", "view-restore-reboot", "gnome-session-reboot"], J["daidai"], g_restart)
tray(["system-log-out", "system-logout", "gnome-session-logout", "logout"], J["nezumi"], g_logout)
tray(["system-suspend", "system-hibernate", "gnome-session-suspend", "weather-clear-night-suspend"], J["kon"], g_moon)
tray(["user-available", "user-online", "emblem-default"], J["matcha"], mk_user("avail"))
tray(["user-away", "user-idle"], J["kincha"], mk_user("away"))
tray(["user-busy", "user-invisible-busy"], J["shu"], mk_user("busy"))
tray(["user-offline", "user-invisible"], J["nezumi"], mk_user("off"))
tray(["location-services-active", "mark-location", "find-location", "preferences-system-location", "geoclue"], J["shu"], g_maps)
tray(["media-record", "screen-recorder", "media-record-active", "org.gnome.Screenshot-recording"], J["shu"], g_record)
tray(["screenshot", "applets-screenshooter", "org.gnome.Screenshot", "accessories-screenshot", "applets-screenshooter-symbolic-color"], J["sora"], g_cap)
tray(["media-playback-start", "media-playback-start-rtl"], J["fuji"], g_play)
tray(["media-playback-pause"], J["fuji"], g_pause)
tray(["media-playback-stop"], J["fuji"], g_stop)
tray(["media-skip-forward", "media-seek-forward"], J["fuji"], g_next)
tray(["media-skip-backward", "media-seek-backward"], J["fuji"], g_prev)
tray(["power-profile-balanced", "power-profile-balanced-rtl"], J["sora"], g_gauge)
tray(["power-profile-performance", "power-profile-performance-rtl"], J["shu"], g_bolt)
tray(["power-profile-power-saver", "power-profile-power-saver-rtl"], J["matcha"], g_leaf)
tray(["emblem-synchronizing", "view-refresh", "sync-synchronizing", "state-sync", "nextcloud-sync", "dropbox-syncing"], J["sora"], g_sync)
tray(["emblem-ok", "emblem-checked", "sync-synchronized", "dialog-ok", "state-ok", "task-complete"], J["matcha"], g_check)
tray(["input-keyboard-tray", "ibus-keyboard", "ibus", "fcitx-keyboard", "keyboard-layout", "preferences-desktop-locale"], J["fuji"], g_keyboard)
tray(["accessibility", "preferences-desktop-accessibility", "org.gnome.Settings-accessibility"], J["sora"], lambda T, c: C(64, 64, 30, "none", 1, f'stroke="{W}" stroke-width="6"') + C(64, 48, 6, W) + P("M44 58 H84 M64 58 V76 M64 76 L54 90 M64 76 L74 90", "none", W, 6))
tray(["edit-paste-clipboard", "clipboard", "edit-paste", "klipper", "parcellite"], J["kincha"], lambda T, c: R(40, 40, 48, 54, 9, W) + R(52, 32, 24, 14, 6, W) + R(52, 28, 24, 12, 5, c[1], .0) + R(50, 60, 28, 5, 2.5, c[1]) + R(50, 72, 20, 5, 2.5, c[1]))
tray(["caffeine-cup-full", "caffeine", "caffeine-cup-empty", "coffee"], J["cha"], lambda T, c: P("M40 52 H84 V74 Q84 92 62 92 Q40 92 40 74Z", W) + P("M84 58 H92 Q98 58 98 66 Q98 74 90 74 H84", "none", W, 6) + P("M54 40 Q50 34 54 30 M66 40 Q62 34 66 30", "none", W, 4.5))


# =====================================================================
#                    KDE PLASMA ADDITIONS (names used by Plasma / KDE apps)
# =====================================================================
add(A, ["org.kde.dolphin", "dolphin", "kfm", "system-file-manager-kde", "org.kde.dolphin-simple"], "pale", None, g_files)
add(A, ["org.kde.konsole", "konsole", "yakuake", "org.kde.yakuake", "utilities-terminal-kde"], "pale", None, g_terminal)
add(A, ["org.kde.kate", "kate", "org.kde.kwrite", "kwrite", "kwrite-kde"], "pale", None, g_texteditor)
add(A, ["org.kde.kcalc", "kcalc"], "pale", None, g_calculator)
add(A, ["systemsettings", "org.kde.systemsettings", "kdesystemsettings", "kcmshell5", "kcmshell6"], "color", J["nezumi"], g_settings)
add(A, ["org.kde.kinfocenter", "kinfocenter", "hwinfo"], "color", J["sora"], g_info)
add(A, ["org.kde.discover", "plasmadiscover", "org.kde.discover.notifier"], "color", J["sora"], g_software)
add(A, ["org.kde.gwenview", "gwenview", "org.kde.gwenview-symbolic"], "color", J["sakura"], g_loupe)
add(A, ["org.kde.okular", "okular"], "color", J["shu"], g_evince)
add(A, ["org.kde.ark", "ark"], "color", J["cha"], g_archive)
add(A, ["org.kde.spectacle", "spectacle"], "color", J["sora"], g_cap)
add(A, ["org.kde.elisa", "elisa", "org.kde.juk", "juk"], "color", J["ume"], g_music)
add(A, ["org.kde.haruna", "haruna", "org.kde.dragonplayer", "dragonplayer"], "color", J["sumi"], g_video)
add(A, ["org.kde.korganizer", "korganizer", "org.kde.kalendar", "kalendar", "office-calendar"], "pale", None, g_calendar)
add(A, ["org.kde.kaddressbook", "kaddressbook"], "color", J["fuji"], g_contacts)
add(A, ["org.kde.kclock", "kclock"], "color", J["kon"], g_clocks)
add(A, ["org.kde.kmail2", "kmail", "kmail2", "org.kde.kmail"], "color", J["fuji"], g_thunderbird)
add(A, ["org.kde.plasma-systemmonitor", "plasma-systemmonitor", "ksysguard", "org.kde.ksysguard"], "color", J["matcha"], g_sysmon)
add(A, ["org.kde.partitionmanager", "partitionmanager", "org.kde.kdiskfree", "kdf"], "color", J["nezumi"], g_disk)
add(A, ["org.kde.kfind", "kfind", "system-search", "org.kde.krunner", "krunner"], "color", J["asagi"], lambda T, c: C(54, 54, 24, "none", 1, f'stroke="{W}" stroke-width="9"') + P("M72 72 L94 94", "none", W, 11))
add(A, ["org.kde.kolourpaint", "kolourpaint", "org.kde.kcolorchooser", "kcolorchooser"], "color", J["sakura"], g_krita)
add(A, ["org.kde.kwalletmanager5", "org.kde.kwalletmanager", "kwalletmanager", "kwalletmanager5", "kwalletd", "kwalletd5", "kwalletd6"], "color", J["kincha"], g_key)
add(A, ["kdeconnect", "org.kde.kdeconnect.app", "kdeconnect-sms", "org.kde.kdeconnect.sms", "kdeconnect-tray", "kdeconnect-tray-default"], "color", J["sora"], g_phone)
add(A, ["org.kde.kfontview", "kfontview", "org.kde.kfontinst", "kfontinst"], "color", J["sakura"], g_fontviewer)
add(A, ["org.kde.kdenlive", "kdenlive", "org.kde.kdenlive.desktop"], "color", J["asagi"], g_video)
# Kickoff / application menu categories
add(A, ["applications-internet"], "color", J["asagi"], g_network)
add(A, ["applications-office"], "color", J["sora"], g_writer)
add(A, ["applications-multimedia", "applications-multimedia-kde"], "color", J["fuji"], g_music)
add(A, ["applications-development"], "color", J["sumi"], lambda T, c: P("M48 48 L32 64 L48 80 M80 48 L96 64 L80 80 M70 42 L58 86", "none", W, 8))
add(A, ["applications-games"], "color", J["ume"], g_gamepad)
add(A, ["applications-system", "applications-system-kde"], "color", J["nezumi"], g_settings)
add(A, ["applications-utilities"], "color", J["kincha"], g_tweaks)
add(A, ["applications-education", "applications-education-kde"], "color", J["matcha"], g_book)
add(A, ["applications-science"], "color", J["wakatake"], g_sysmon)
add(A, ["applications-other", "applications-all"], "color", J["nezumi"], g_shell)
# System Settings categories
add(A, ["preferences-desktop-color", "preferences-desktop-theme-global", "preferences-desktop-icons", "preferences-desktop-theme-applications"], "color", J["sakura"], g_krita)
add(A, ["preferences-desktop-display", "preferences-desktop-display-color", "preferences-desktop-screensaver"], "color", J["asagi"], g_monitor)
add(A, ["preferences-desktop-notification", "preferences-desktop-notification-bell", "preferences-system-notifications-kde"], "color", J["sakura"], g_bell)
add(A, ["preferences-desktop-keyboard", "preferences-desktop-input-devices", "input-keyboard-virtual"], "color", J["fuji"], g_keyboard)
add(A, ["preferences-desktop-locale", "preferences-desktop-text-to-speech", "preferences-desktop-font"], "color", J["wakatake"], g_characters)
add(A, ["preferences-system-bluetooth"], "color", J["sora"], g_bt)
add(A, ["preferences-system-power-management", "preferences-system-power"], "color", J["kincha"], g_bolt)
add(A, ["preferences-system-time", "preferences-system-time-kde", "preferences-system-clock"], "color", J["kon"], g_clocks)
add(A, ["preferences-system-windows", "preferences-system-windows-behavior", "preferences-system-windows-effects"], "color", J["sora"], lambda T, c: R(30, 40, 46, 34, 9, W, .9) + R(52, 58, 46, 34, 9, W))
add(A, ["preferences-system-login", "preferences-system-session-services", "preferences-desktop-user-password"], "color", J["ume"], g_lock)
add(A, ["preferences-desktop-user", "system-users", "user-identity", "preferences-system-accounts"], "color", J["fuji"], g_person)
add(A, ["preferences-desktop-sound", "preferences-system-sound", "audio-volume-high-kde"], "color", J["fuji"], mk_vol(3))
add(A, ["preferences-desktop-wallpaper-kde", "preferences-desktop-activities", "preferences-activities"], "color", J["asagi"], lambda T, c: R(30, 36, 68, 56, 12, W) + C(48, 54, 6, c[1]) + poly("36,84 54,64 66,78 76,70 92,84", c[1]))
# Plasma tray / status names (Breeze naming)
for lvl in range(0, 101, 10):
    col = J["matcha"] if lvl >= 60 else (J["kincha"] if lvl >= 30 else J["shu"])
    tray([f"battery-{lvl:03d}"] + (["battery-100"] if lvl == 100 else []), col, mk_batt(max(lvl, 8) / 100))
    tray([f"battery-{lvl:03d}-charging"], J["wakatake"], mk_batt(max(lvl, 8) / 100, True))
tray(["battery-profile-performance", "battery-ups"], J["shu"], mk_batt(.9, True))
for lvl, n in ((100, 3), (75, 3), (50, 2), (25, 1), (0, 0)):
    tray([f"network-wireless-connected-{lvl:02d}", f"network-wireless-{lvl:02d}", f"network-wireless-{lvl}-locked"], J["asagi"] if n else J["kincha"], mk_wifi(n))
tray(["network-wireless-disconnected", "network-wireless-hotspot", "network-mobile-0"], J["nezumi"], mk_wifi(0, True))
tray(["notifications", "notification-active-symbolic-color"], J["sakura"], g_bell)
tray(["notifications-disabled"], J["nezumi"], g_bell_off)
tray(["preferences-system-notifications"], J["sakura"], g_bell)
tray(["plasmavault", "plasmavault-closed", "plasmavault-open", "folder-encrypted"], J["ume"], g_lock)
tray(["dialog-ok-apply", "dialog-ok", "checkbox-checked"], J["matcha"], g_check)
tray(["window-close", "dialog-cancel"], J["shu"], g_error)
tray(["view-visible", "view-conceal", "view-hidden"], J["fuji"], lambda T, c: f'<ellipse cx="64" cy="64" rx="34" ry="22" fill="none" stroke="{W}" stroke-width="7"/>' + C(64, 64, 9, W))
tray(["system-switch-user"], J["fuji"], g_person)
tray(["system-lock-screen-kde"], J["ume"], g_lock)
tray(["go-home-kde"], J["kincha"], lambda T, c: poly("64,34 98,66 88,66 88,94 40,94 40,66 30,66", W))

CTX = {A: "Applications", M: "MimeTypes", PL: "Places", D: "Devices", S: "Status", EM: "Emblems"}


def build(T):
    root = os.path.join(OUT, "Icons", T["name"])
    cats = sorted(CTX)
    count = 0
    uid = 0
    for cat, names, kind, col, glyph, flat in REG:
        uid += 1
        c = col or J["asagi"]
        g = glyph(T, c)
        s = svg_tile(T, kind, c, g, uid, flat)
        d = os.path.join(root, "scalable", cat)
        os.makedirs(d, exist_ok=True)
        for n in names:
            with open(os.path.join(d, n + ".svg"), "w") as fh:
                fh.write(s)
            count += 1
    dirs = ",".join(f"scalable/{c}" for c in cats)
    idx = f"""[Icon Theme]
Name={T['name']}
Comment=Limeless OS - Soft Neumorphism icons with Modern Japanese colours ({'dark' if T['dark'] else 'light'})
Inherits={'breeze-dark,breeze' if T['dark'] else 'breeze'},hicolor
Example=folder
Directories={dirs}
"""
    for c in cats:
        idx += f"""
[scalable/{c}]
Context={CTX[c]}
Size=128
MinSize=16
MaxSize=512
Type=Scalable
"""
    with open(os.path.join(root, "index.theme"), "w") as fh:
        fh.write(idx)
    return count


if __name__ == "__main__":
    for T in (LIGHT, DARK):
        n = build(T)
        print(T["name"], n, "svg files")
