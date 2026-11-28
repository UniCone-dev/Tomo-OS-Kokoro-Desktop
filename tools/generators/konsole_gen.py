#!/usr/bin/env python3
# Kokoro Konsole skins generator (colour schemes + profiles).
# Copyright (c) 2026 UniCone-dev - MIT License
"""Writes Kokoro.colorscheme-style files and Konsole profiles into OUT_DIR.

Usage: konsole_gen.py OUT_DIR
Light/dark pairs for Sakura, Lavender, Mint and Sky plus the base Kokoro pair.
"""
import os, sys

def rgb(h):
    h = h.lstrip("#")
    return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))

def mix(a, b, t):
    a = [int(a.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    b = [int(b.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(a, b))

# ANSI colours per mode (normal, intense). Index order: black red green yellow blue magenta cyan white
ANSI_DARK = [
    ("#3b4258", "#566079"), ("#f2788a", "#ff93a3"), ("#8fd3a4", "#a9e5bb"), ("#f1cf8a", "#f8dfa6"),
    ("#8ea6f2", "#aabdff"), ("#c9a2e8", "#dcbcf6"), ("#78cfe4", "#98e0f1"), ("#d9dff0", "#f4f6fd"),
]
ANSI_LIGHT = [
    ("#56617d", "#7c86a3"), ("#d9566b", "#e8707c"), ("#3f9a63", "#58b07b"), ("#b8832a", "#cf9a42"),
    ("#4a6fd6", "#6a86e4"), ("#8f60b4", "#a67ac8"), ("#2f8fb3", "#4aa8cc"), ("#e6ebf4", "#ffffff"),
]

# accent -> (dark bg, dark fg, light bg, light fg, accent colour)
THEMES = {
    "":         dict(name="Kokoro",          dbg="#232836", dfg="#c3cbe2", lbg="#f3f6fc", lfg="#56617d", acc="#8e96e6"),
    "Sakura":   dict(name="Kokoro Sakura",   dbg="#2c2530", dfg="#eadbe6", lbg="#fdf3f6", lfg="#6d5560", acc="#f4a6ba"),
    "Lavender": dict(name="Kokoro Lavender", dbg="#25222c", dfg="#e2ddf0", lbg="#f6f3fd", lfg="#5d5778", acc="#a597f2"),
    "Mint":     dict(name="Kokoro Mint",     dbg="#1f2a2a", dfg="#d4e8e1", lbg="#f1faf6", lfg="#4a6a60", acc="#7fd0b0"),
    "Sky":      dict(name="Kokoro Sky",      dbg="#1f2733", dfg="#d3e2f2", lbg="#f1f7fd", lfg="#4a6280", acc="#6fb4ee"),
}

def scheme(label, dark, t):
    bg, fg = (t["dbg"], t["dfg"]) if dark else (t["lbg"], t["lfg"])
    ansi = ANSI_DARK if dark else ANSI_LIGHT
    bgi = mix(bg, "#ffffff" if not dark else "#ffffff", 0.06 if dark else 0.55)
    bgf = mix(bg, "#000000", 0.04 if not dark else 0.12)
    fgi = mix(fg, "#ffffff" if dark else "#000000", 0.35 if dark else 0.25)
    fgf = mix(fg, bg, 0.45)
    out = []
    def sec(n, c): out.append("[%s]\nColor=%s\n" % (n, rgb(c)))
    sec("Background", bg); sec("BackgroundFaint", bgf); sec("BackgroundIntense", bgi)
    sec("Foreground", fg); sec("ForegroundFaint", fgf); sec("ForegroundIntense", fgi)
    for i, (n, it) in enumerate(ansi):
        sec("Color%d" % i, n); sec("Color%dFaint" % i, mix(n, bg, 0.4)); sec("Color%dIntense" % i, it)
    out.append("[General]\nAnchor=0.5,0.5\nBlur=true\nColorRandomization=false\n"
               "Description=%s\nOpacity=%s\nWallpaper=\n" % (label, "0.88" if dark else "0.92"))
    return "\n".join(out)

HEADER = "# Kokoro terminal skin - made by UniCone-dev (MIT License)\n"

def profile(label, scheme_name):
    return (HEADER +
        "[Appearance]\nColorScheme=%s\n"
        "Font=JetBrains Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n"
        "LineSpacing=2\nAntiAliasFonts=true\nBoldIntense=true\nUseFontLineCharacters=true\n\n"
        "[Cursor Options]\nCursorShape=1\n\n"
        "[General]\nName=%s\nParent=FALLBACK/\nTerminalMargin=14\nTerminalCenter=false\nIcon=utilities-terminal\n\n"
        "[Interaction Options]\nCopyTextAsHTML=false\nTrimLeadingSpacesInSelectedText=true\n"
        "TrimTrailingSpacesInSelectedText=true\nUnderlineLinksEnabled=true\n\n"
        "[Scrolling]\nHistorySize=20000\nScrollBarPosition=2\n\n"
        "[Terminal Features]\nBlinkingCursorEnabled=true\nFlowControlEnabled=false\n" % (scheme_name, label))

def main(out):
    os.makedirs(out, exist_ok=True)
    written = []
    for key, t in THEMES.items():
        for dark in (False, True):
            ident = "Kokoro" + key + ("Dark" if dark else "")
            label = t["name"] + (" Dark" if dark else " Light" if key else "")
            if not key and not dark:
                label = "Kokoro Light"
            if not key and dark:
                label = "Kokoro Dark"
            with open(os.path.join(out, ident + ".colorscheme"), "w") as f:
                f.write(HEADER + scheme(label, dark, t))
            with open(os.path.join(out, ident + ".profile"), "w") as f:
                f.write(profile(label, ident))
            written.append(ident)
    print("wrote", len(written) * 2, "files:", ", ".join(written))

if __name__ == "__main__":
    main(sys.argv[1])
