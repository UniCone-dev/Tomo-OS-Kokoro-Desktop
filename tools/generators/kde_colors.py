#!/usr/bin/env python3
"""KDE colour schemes (.colors) and Konsole colour schemes for Kokoro."""
import os

def rgb(h):
    h = h.lstrip("#"); return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))

LIGHT = dict(
    name="Kokoro", title="Kokoro Light",
    win_bg="#E6EBF4", win_alt="#DCE3F0", fg="#56617D", fg_dim="#8E99B5",
    view_bg="#F3F6FC", view_alt="#EAEFF8", btn_bg="#E9EEF7", btn_alt="#DEE5F1",
    sel_bg="#7C86D6", sel_fg="#FFFFFF", tip_bg="#F8FAFE", tip_fg="#56617D",
    head_bg="#97DCC0", head_alt="#86D0B2", head_fg="#2C5A4B", head_dim="#4F7F6E",
    focus="#7C86D6", hover="#9AA3E8",
    link="#5C77D6", visited="#8E64BE", neg="#DC5F6E", neu="#E5A04C", pos="#64A67A", active="#E5A04C",
    comp_bg="#2A3040", comp_alt="#323850", comp_fg="#C3CBE2",
    wm_a_bg="#97DCC0", wm_a_fg="#2C5A4B", wm_i_bg="#DCE3F0", wm_i_fg="#8E99B5",
    dark=False,
)
DARK = dict(
    name="KokoroDark", title="Kokoro Dark",
    win_bg="#232836", win_alt="#2B3142", fg="#C3CBE2", fg_dim="#7C87A5",
    view_bg="#1C202C", view_alt="#222737", btn_bg="#2B3142", btn_alt="#343B50",
    sel_bg="#8F9BF0", sel_fg="#1A1E2A", tip_bg="#30364A", tip_fg="#C3CBE2",
    head_bg="#3A7469", head_alt="#336A60", head_fg="#EAFFF7", head_dim="#A9D9CB",
    focus="#8F9BF0", hover="#A7B1FF",
    link="#8FA6FF", visited="#B79AE0", neg="#EE7E8B", neu="#F0B864", pos="#8CC59E", active="#F0B864",
    comp_bg="#E6EBF4", comp_alt="#DCE3F0", comp_fg="#56617D",
    wm_a_bg="#3A7469", wm_a_fg="#EAFFF7", wm_i_bg="#2B3142", wm_i_fg="#7C87A5",
    dark=True,
)

def section(title, bg, alt, fg, dim, T, focus=None, hover=None):
    return f"""[{title}]
BackgroundAlternate={rgb(alt)}
BackgroundNormal={rgb(bg)}
DecorationFocus={rgb(focus or T['focus'])}
DecorationHover={rgb(hover or T['hover'])}
ForegroundActive={rgb(T['active'])}
ForegroundInactive={rgb(dim)}
ForegroundLink={rgb(T['link'])}
ForegroundNegative={rgb(T['neg'])}
ForegroundNeutral={rgb(T['neu'])}
ForegroundNormal={rgb(fg)}
ForegroundPositive={rgb(T['pos'])}
ForegroundVisited={rgb(T['visited'])}
"""

def scheme(T):
    d = T["dark"]
    out = f"""[ColorEffects:Disabled]
Color={rgb('#383C48' if d else '#B7C0D8')}
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color={rgb('#6F7790' if d else '#9AA4C0')}
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

"""
    out += section("Colors:Button", T["btn_bg"], T["btn_alt"], T["fg"], T["fg_dim"], T) + "\n"
    out += section("Colors:Complementary", T["comp_bg"], T["comp_alt"], T["comp_fg"], T["fg_dim"], T) + "\n"
    out += section("Colors:Header", T["head_bg"], T["head_alt"], T["head_fg"], T["head_dim"], T, focus=T["sel_bg"]) + "\n"
    out += f"[Colors:Header][Inactive]\nBackgroundNormal={rgb(T['win_alt'])}\nBackgroundAlternate={rgb(T['win_bg'])}\nForegroundNormal={rgb(T['fg_dim'])}\n\n"
    out += f"""[Colors:Selection]
BackgroundAlternate={rgb(T['sel_bg'])}
BackgroundNormal={rgb(T['sel_bg'])}
DecorationFocus={rgb(T['sel_bg'])}
DecorationHover={rgb(T['hover'])}
ForegroundActive={rgb(T['sel_fg'])}
ForegroundInactive={rgb(T['sel_fg'])}
ForegroundLink={rgb(T['sel_fg'])}
ForegroundNegative={rgb('#FFD6DA' if not d else '#8A2B38')}
ForegroundNeutral={rgb('#FFE9C4' if not d else '#6B4A12')}
ForegroundNormal={rgb(T['sel_fg'])}
ForegroundPositive={rgb('#D9F5E2' if not d else '#1F5A36')}
ForegroundVisited={rgb(T['sel_fg'])}

"""
    out += section("Colors:Tooltip", T["tip_bg"], T["view_alt"], T["tip_fg"], T["fg_dim"], T) + "\n"
    out += section("Colors:View", T["view_bg"], T["view_alt"], T["fg"], T["fg_dim"], T) + "\n"
    out += section("Colors:Window", T["win_bg"], T["win_alt"], T["fg"], T["fg_dim"], T) + "\n"
    out += f"""[General]
ColorScheme={T['name']}
Name={T['title']}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={rgb(T['wm_a_bg'])}
activeBlend={rgb(T['wm_a_fg'])}
activeForeground={rgb(T['wm_a_fg'])}
inactiveBackground={rgb(T['wm_i_bg'])}
inactiveBlend={rgb(T['wm_i_fg'])}
inactiveForeground={rgb(T['wm_i_fg'])}
"""
    return out

KONSOLE = {
    False: dict(bg="#F3F6FC", bgi="#FFFFFF", fg="#56617D", fgi="#3E4863", c=["#56617D", "#DC5F6E", "#64A67A", "#C99A3E", "#5C77D6", "#9A74B2", "#4E9BBF", "#E6EBF4"],
                ci=["#7C86A3", "#E8707C", "#7DBB92", "#E5B55F", "#7C86D6", "#B08CC9", "#6FC3DA", "#FFFFFF"]),
    True: dict(bg="#232836", bgi="#2B3142", fg="#C3CBE2", fgi="#E3E8F7", c=["#2B3142", "#EE7E8B", "#8CC59E", "#F0B864", "#8F9BF0", "#C2A5E0", "#86CBDD", "#C3CBE2"],
               ci=["#4A5470", "#F59AA5", "#A5D8B3", "#F6D07E", "#A7B1FF", "#D6C0EE", "#A5DCEB", "#FFFFFF"]),
}

def konsole(T):
    k = KONSOLE[T["dark"]]
    s = f"[Background]\nColor={rgb(k['bg'])}\n\n[BackgroundIntense]\nColor={rgb(k['bgi'])}\n\n[Foreground]\nColor={rgb(k['fg'])}\n\n[ForegroundIntense]\nColor={rgb(k['fgi'])}\n\n"
    for i in range(8):
        s += f"[Color{i}]\nColor={rgb(k['c'][i])}\n\n[Color{i}Intense]\nColor={rgb(k['ci'][i])}\n\n"
    s += f"[General]\nAnchor=0.5,0.5\nBlur=true\nColorRandomization=false\nDescription={T['title']}\nOpacity=0.92\nWallpaper=\n"
    return s

def build(out):
    cs = os.path.join(out, "ColorSchemes"); ks = os.path.join(out, "Konsole")
    os.makedirs(cs, exist_ok=True); os.makedirs(ks, exist_ok=True)
    for T in (LIGHT, DARK):
        open(os.path.join(cs, T["name"] + ".colors"), "w").write(scheme(T))
        open(os.path.join(ks, T["name"] + ".colorscheme"), "w").write(konsole(T))

if __name__ == "__main__":
    import sys, configparser
    out = sys.argv[1] if len(sys.argv) > 1 else "out"
    build(out)
    for n in ("Kokoro", "KokoroDark"):
        c = configparser.RawConfigParser(); c.optionxform = str
        c.read(os.path.join(out, "ColorSchemes", n + ".colors"))
        print(n, len(c.sections()), "sections OK")
