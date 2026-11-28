#!/usr/bin/env python3
"""Plymouth boot splash theme (script module): logo + wordmark + progress bar + password prompt. Light and dark variants."""
import os, io
import numpy as np
from PIL import Image
import resvg_py
import brand as BR

def png_bytes(svg, w=None, h=None, zoom=None):
    kw = {}
    if w: kw["width"] = w
    if h: kw["height"] = h
    if zoom: kw["zoom"] = zoom
    return bytes(resvg_py.svg_to_bytes(svg_string=svg, **kw))

def pill(w, h, fill_stops=None, color=None):
    if fill_stops:
        defs = '<linearGradient id="g" x1="0" y1="0" x2="1" y2="0">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in fill_stops) + '</linearGradient>'
        fill = "url(#g)"
    else:
        defs, fill = "", color
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><defs>{defs}</defs><rect width="{w}" height="{h}" rx="{h/2}" fill="{fill}"/></svg>'

THEMES = {
    "": dict(top=(0.933, 0.949, 0.980), bot=(0.851, 0.878, 0.933), fg="#56617D", fg2="#8E99B5", track="#CBD3E4", entry="#F3F6FC", entry_stroke="#C5CEE2", bullet="#56617D", bgtop="#EEF2FA", bgbot="#D9E0EE"),
    "-dark": dict(top=(0.169, 0.192, 0.267), bot=(0.106, 0.122, 0.169), fg="#E3E8F7", fg2="#9AA6C6", track="#3A4259", entry="#2A3040", entry_stroke="#454F6B", bullet="#E3E8F7", bgtop="#2B3144", bgbot="#1B1F2B"),
}

SCRIPT = r'''# Limeless boot splash - Plymouth "script" module
Window.SetBackgroundTopColor(%(tr).3f, %(tg).3f, %(tb).3f);
Window.SetBackgroundBottomColor(%(br).3f, %(bg).3f, %(bb).3f);

sw = Window.GetWidth();
sh = Window.GetHeight();
cx = sw / 2;

# ---- logo (gently breathing)
logo_img = Image("logo.png");
logo = Sprite(logo_img);
logo_y = sh * 0.38 - logo_img.GetHeight() / 2;
logo.SetPosition(cx - logo_img.GetWidth() / 2, logo_y, 10);

# ---- wordmark
word_img = Image("word.png");
word = Sprite(word_img);
word.SetPosition(cx - word_img.GetWidth() / 2, logo_y + logo_img.GetHeight() + 24, 10);

# ---- progress bar
track_img = Image("progress-bg.png");
track = Sprite(track_img);
tx = cx - track_img.GetWidth() / 2;
ty = sh * 0.76;
track.SetPosition(tx, ty, 10);

fill_img = Image("progress-fill.png");
fill = Sprite();
fill.SetPosition(tx, ty, 11);

target = 0;
shown = 0;
tick = 0;

fun refresh_callback () {
  global.tick = global.tick + 1;
  # breathing logo
  op = 0.86 + 0.14 * Math.Sin(global.tick / 18);
  global.logo.SetOpacity(op);
  # ease progress bar towards target
  global.shown = global.shown + (global.target - global.shown) * 0.06;
  w = Math.Int(global.fill_img.GetWidth() * global.shown);
  if (w < 12) w = 12;
  global.fill.SetImage(global.fill_img.Scale(w, global.fill_img.GetHeight()));
}
Plymouth.SetRefreshFunction(refresh_callback);

fun boot_progress_callback (duration, progress) {
  if (progress > 1) progress = 1;
  global.target = progress;
}
Plymouth.SetBootProgressFunction(boot_progress_callback);

# ---- disk-encryption / password prompt
entry_img = Image("entry.png");
entry = Sprite(entry_img);
entry.SetPosition(cx - entry_img.GetWidth() / 2, sh * 0.60, 12);
entry.SetOpacity(0);

bullet_img = Image("bullet.png");
for (i = 0; i < 24; i++) {
  bullet[i] = Sprite(bullet_img);
  bullet[i].SetPosition(cx - 134 + i * 11.5, sh * 0.60 + 17, 13);
  bullet[i].SetOpacity(0);
}

fun display_password_callback (prompt, bullets) {
  global.entry.SetOpacity(1);
  for (i = 0; i < 24; i++) {
    if (i < bullets) global.bullet[i].SetOpacity(1);
    else global.bullet[i].SetOpacity(0);
  }
}
Plymouth.SetDisplayPasswordFunction(display_password_callback);

fun display_normal_callback () {
  global.entry.SetOpacity(0);
  for (i = 0; i < 24; i++) global.bullet[i].SetOpacity(0);
}
Plymouth.SetDisplayNormalFunction(display_normal_callback);
'''

def build(out, name, kanji, desc):
    n = name.lower()
    for suf, T in THEMES.items():
        d = os.path.join(out, "Plymouth", n + suf)
        os.makedirs(d, exist_ok=True)
        # logo (flat mark) and wordmark
        open(f"{d}/logo.png", "wb").write(png_bytes(BR.logo_flat(), 240, 240))
        wm = BR.wordmark_svg(name, kanji, T["fg"], T["fg2"], size=56)
        open(f"{d}/word.png", "wb").write(png_bytes(wm, zoom=1.0))
        open(f"{d}/progress-bg.png", "wb").write(png_bytes(pill(440, 10, color=T["track"])))
        open(f"{d}/progress-fill.png", "wb").write(png_bytes(pill(440, 10, [(0, BR.SAKURA), (.5, BR.FUJI), (1, BR.ASAGI)])))
        entry = (f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="46"><rect x="1" y="1" width="318" height="44" rx="22" fill="{T["entry"]}" stroke="{T["entry_stroke"]}" stroke-width="2"/></svg>')
        open(f"{d}/entry.png", "wb").write(png_bytes(entry))
        open(f"{d}/bullet.png", "wb").write(png_bytes(f'<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12"><circle cx="6" cy="6" r="5" fill="{T["bullet"]}"/></svg>'))
        s = SCRIPT % dict(tr=T["top"][0], tg=T["top"][1], tb=T["top"][2], br=T["bot"][0], bg=T["bot"][1], bb=T["bot"][2])
        open(f"{d}/{n}{suf}.script", "w").write(s.replace("Limeless", name))
        open(f"{d}/{n}{suf}.plymouth", "w").write(
            f"[Plymouth Theme]\nName={name}{' Dark' if suf else ''}\nDescription={desc}\nModuleName=script\n\n[script]\n"
            f"ImageDir=/usr/share/plymouth/themes/{n}{suf}\nScriptFile=/usr/share/plymouth/themes/{n}{suf}/{n}{suf}.script\n")
        # preview 1920x1080 (approximation of what the script draws)
        W, H = 1920, 1080
        top, bot = np.array(T["top"]) * 255, np.array(T["bot"]) * 255
        t = np.linspace(0, 1, H)[:, None, None]
        bg = Image.fromarray((top * (1 - t) + bot * t).astype("uint8").repeat(W, axis=1)).convert("RGBA")
        def paste(p, x, y):
            im = Image.open(p).convert("RGBA"); bg.alpha_composite(im, (int(x), int(y))); return im
        lg = Image.open(f"{d}/logo.png"); ly = H * 0.38 - lg.size[1] / 2
        bg.alpha_composite(lg.convert("RGBA"), (int(W / 2 - lg.size[0] / 2), int(ly)))
        wd = Image.open(f"{d}/word.png").convert("RGBA"); bg.alpha_composite(wd, (int(W / 2 - wd.size[0] / 2), int(ly + lg.size[1] + 24)))
        tr = Image.open(f"{d}/progress-bg.png").convert("RGBA"); bg.alpha_composite(tr, (int(W / 2 - 220), int(H * 0.76)))
        fl = Image.open(f"{d}/progress-fill.png").convert("RGBA").resize((290, 10)); bg.alpha_composite(fl, (int(W / 2 - 220), int(H * 0.76)))
        bg.convert("RGB").save(os.path.join(out, f"Preview-Splash{'-Dark' if suf else '-Light'}.png"))
    # Plymouth assets are installed by the single package-root install.sh.


if __name__ == "__main__":
    import sys
    build(sys.argv[1] if len(sys.argv) > 1 else "out", "Asagi", "浅葱", "Asagi boot splash")
    print("plymouth done")
