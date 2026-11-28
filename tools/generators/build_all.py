#!/usr/bin/env python3
"""Build the complete Tomo OS / Kokoro Desktop theme pack for KDE Plasma 6.
   python3 build_all.py [--out DIR]
Needs: pillow numpy resvg-py fonttools  (+ PySide6 only if you want to regenerate preview images)."""
import argparse, io, json, os, shutil, subprocess, sys, configparser
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
ap = argparse.ArgumentParser()
ap.add_argument("--out", default=os.path.join(os.path.dirname(HERE), "Tomo-OS_Kokoro-Desktop-Theme"))
ap.add_argument("--no-previews", action="store_true")
args = ap.parse_args()
OUT = args.out
OS_NAME, OS_KANJI, OS_MEANING = "Tomo", "友", "friend, companion"
DE_NAME, DE_KANJI, DE_MEANING = "Kokoro", "心", "heart, mind, spirit"

shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
TMP = os.path.join(os.path.dirname(OUT), "_build_tmp"); shutil.rmtree(TMP, ignore_errors=True); os.makedirs(TMP)

def w(path, s, x=False):
    p = os.path.join(OUT, path); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w", encoding="utf-8").write(s)
    if x: os.chmod(p, 0o755)

def png(svg, path, width=None):
    import resvg_py
    kw = {"width": width, "height": width} if width else {}
    open(path, "wb").write(bytes(resvg_py.svg_to_bytes(svg_string=svg, **kw)))

# ------------------------------------------------------------------ 1. icons
print("icons ...")
subprocess.check_call([sys.executable, "build_icons.py", TMP], cwd=HERE, stdout=subprocess.DEVNULL)
import rebrand
rebrand.rebrand(os.path.join(TMP, "Icons"), "Limeless", DE_NAME)
shutil.copytree(os.path.join(TMP, "Icons"), os.path.join(OUT, "Icons"))

# ------------------------------------------------------------------ 2. colours, Plasma style, Aurorae
print("colour schemes, Plasma style, Aurorae ...")
import kde_colors, kde_plasmatheme, kde_aurorae
kde_colors.build(OUT); kde_plasmatheme.build(OUT); kde_aurorae.build(OUT)

# ------------------------------------------------------------------ 3. branding
print("branding ...")
import brand as BR
for name, kanji, meaning in ((OS_NAME, OS_KANJI, OS_MEANING), (DE_NAME, DE_KANJI, DE_MEANING)):
    t = os.path.join(TMP, "brand_" + name.lower()); os.makedirs(t)
    BR.build_brand(t, name, kanji, meaning)
    shutil.copytree(os.path.join(t, "Branding"), os.path.join(OUT, "Branding", name.lower()))
# os-release for Tomo OS
w("Branding/os-release.tomo.example", f'''# /etc/os-release for Tomo OS (Debian based).  Keep ID_LIKE=debian.
NAME="Tomo OS"
PRETTY_NAME="Tomo OS ({OS_KANJI}) - Kokoro Desktop"
ID=tomo
ID_LIKE=debian
VERSION_ID="0.1"
VERSION="0.1 (alpha)"
HOME_URL="https://example.com/tomo"
LOGO=tomo-logo
VARIANT="Kokoro Desktop"
VARIANT_ID=kokoro
# Tomo ({OS_KANJI}) = {OS_MEANING}.   Kokoro ({DE_KANJI}) = {DE_MEANING}.
''')

# logo into the icon themes (Kickoff launcher, About page, symbolic variants)
import build_icons as BI
def sym_logo():
    defs, body = BR.mark_glyph(mono="currentColor")
    css = '<style type="text/css" id="current-color-scheme">.ColorScheme-Text { color:#232629; }</style>'
    return BR.svg_wrap(css, f'<g class="ColorScheme-Text" style="color:#232629">{body}</g>', 16, 16, "22 22 84 84")
for T in (BI.LIGHT, BI.DARK):
    th = DE_NAME + ("-Dark" if T["dark"] else "")
    tile = open(os.path.join(OUT, "Branding", "tomo", f"tomo-logo-tile-{'dark' if T['dark'] else 'light'}.svg")).read()
    apps = os.path.join(OUT, "Icons", th, "scalable", "apps")
    for nm in ("start-here", "start-here-kde", "start-here-kde-plasma", "start-here-gnome", "distributor-logo", "debian-logo", "kde", "plasma", "tomo", "tomo-logo", "kokoro", "kokoro-logo", "distributor-logo-kde"):
        open(os.path.join(apps, nm + ".svg"), "w").write(tile)
    for nm in ("start-here-symbolic", "start-here-kde-symbolic", "distributor-logo-symbolic", "tomo-logo-symbolic", "kokoro-logo-symbolic"):
        open(os.path.join(apps, nm + ".svg"), "w").write(sym_logo())

# ------------------------------------------------------------------ 4. wallpapers (static packages)
print("wallpapers ...")
import wallpapers as WP
WP.build(TMP)
wd = os.path.join(TMP, "Wallpapers")
from PIL import Image
packs = [("KokoroNeumorph", "Kokoro Neumorph", "limeless-light.jpg", "limeless-dark.jpg"),
         ("KokoroDawn", "Kokoro Dawn & Dusk", "limeless-dawn.jpg", "limeless-dusk.jpg"),
         ("KokoroSeigaiha", "Kokoro Seigaiha", "limeless-seigaiha.jpg", None)]
for pid, pname, light, dark in packs:
    base = os.path.join(OUT, "Wallpapers", pid, "contents")
    os.makedirs(os.path.join(base, "images"), exist_ok=True)
    shutil.copy(os.path.join(wd, light), os.path.join(base, "images", "3840x2160.jpg"))
    if dark:
        os.makedirs(os.path.join(base, "images_dark"), exist_ok=True)
        shutil.copy(os.path.join(wd, dark), os.path.join(base, "images_dark", "3840x2160.jpg"))
    Image.open(os.path.join(wd, light)).resize((800, 450), Image.LANCZOS).save(os.path.join(base, "screenshot.jpg"), quality=88)
    w(f"Wallpapers/{pid}/metadata.json", json.dumps({"KPlugin": {"Authors": [{"Name": "UniCone-dev"}], "Id": pid, "License": "MIT", "Name": pname}}, indent=2) + "\n")

# ------------------------------------------------------------------ 5. animated wallpaper plugin
print("wallpaper plugin ...")
Q = os.path.join(HERE, "qml")
def qml(name): return open(os.path.join(Q, name), encoding="utf-8").read()
pl = "Wallpaper-Plugin/org.kokoro.dynamic"
w(f"{pl}/metadata.json", json.dumps({"KPlugin": {"Authors": [{"Name": "UniCone-dev"}], "Description": "Pastel sky that follows the time of day, drifting orbs, a turning enso ring and night stars.",
    "Icon": "preferences-desktop-wallpaper", "Id": "org.kokoro.dynamic", "License": "MIT", "Name": "Kokoro Dynamic", "Version": "1.0"},
    "KPackageStructure": "Plasma/Wallpaper", "X-Plasma-API-Minimum-Version": "6.0"}, indent=2) + "\n")
w(f"{pl}/contents/ui/main.qml", qml("WallpaperMain.qml")); w(f"{pl}/contents/ui/config.qml", qml("WallpaperConfig.qml"))
w(f"{pl}/contents/ui/KokoroBackground.qml", qml("KokoroBackground.qml"))
w(f"{pl}/contents/config/main.xml", '''<?xml version="1.0" encoding="UTF-8"?>
<kcfg xmlns="http://www.kde.org/standards/kcfg/1.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
      xsi:schemaLocation="http://www.kde.org/standards/kcfg/1.0 http://www.kde.org/standards/kcfg/1.0/kcfg.xsd">
  <group name="General">
    <entry name="Mode" type="String"><default>auto</default></entry>
    <entry name="Animate" type="Bool"><default>true</default></entry>
    <entry name="Intensity" type="Int"><default>100</default><min>0</min><max>100</max></entry>
  </group>
</kcfg>
''')
os.makedirs(os.path.join(OUT, pl, "contents", "previews"), exist_ok=True)

# ------------------------------------------------------------------ 6. Global themes (Look and Feel) with animated splash
print("global themes ...")
def render_png_assets(d, dark):
    fg, fg2 = ("#E3E8F7", "#A9B3D6") if dark else ("#56617D", "#8E99B5")
    os.makedirs(d, exist_ok=True)
    png(BR.logo_flat(), os.path.join(d, "logo.png"), 380)
    png(BR.wordmark_svg(OS_NAME, OS_KANJI, fg, fg2, size=56), os.path.join(d, "wordmark.png"))
LNF = {
    "light": dict(id="org.kokoro.light", name="Kokoro Light", scheme="Kokoro", icons="Kokoro", theme="Kokoro", deco="KokoroMint", bg="#E6EBF4", dark=False),
    "dark": dict(id="org.kokoro.dark", name="Kokoro Dark", scheme="KokoroDark", icons="Kokoro-Dark", theme="Kokoro-Dark", deco="KokoroMintDark", bg="#232836", dark=True),
}
LAYOUT_JS = '''// Kokoro Desktop default layout: floating dock at the bottom, desktop widgets, animated wallpaper.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.floor(gridUnit * 3.2 / 2);
panel.alignment = "center";
panel.lengthMode = "fit";
panel.floating = true;
panel.opacity = "adaptive";
panel.addWidget("org.kde.plasma.kickoff");
panel.addWidget("org.kde.plasma.icontasks");
panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");

var ds = desktops();
for (var i = 0; i < ds.length; i++) {
    var d = ds[i];
    d.wallpaperPlugin = "org.kokoro.dynamic";
    d.currentConfigGroup = ["Wallpaper", "org.kokoro.dynamic", "General"];
    d.writeConfig("Mode", "auto");
    d.writeConfig("Animate", "true");
    d.writeConfig("Intensity", "100");
    d.addWidget("org.kde.plasma.analogclock", gridUnit * 3, gridUnit * 3, gridUnit * 14, gridUnit * 14);
    d.addWidget("org.kde.plasma.weather", gridUnit * 19, gridUnit * 3, gridUnit * 18, gridUnit * 10);
    d.addWidget("org.kde.plasma.notes", gridUnit * 3, gridUnit * 19, gridUnit * 14, gridUnit * 12);
}
'''
for key, L in LNF.items():
    root = f"LookAndFeel/{L['id']}"
    w(f"{root}/metadata.json", json.dumps({"KPlugin": {"Authors": [{"Name": "UniCone-dev"}], "Category": "", "Description": f"{L['name']} - soft neumorphic, animated global theme for Kokoro Desktop (Tomo OS)",
        "Id": L["id"], "License": "MIT", "Name": L["name"], "ServiceTypes": ["Plasma/LookAndFeel"], "Version": "1.0", "Website": ""},
        "KPackageStructure": "Plasma/LookAndFeel", "X-Plasma-APIVersion": "2"}, indent=4) + "\n")
    w(f"{root}/contents/defaults", f'''[kcminputrc][Mouse]
cursorTheme=breeze_cursors

[kdeglobals][General]
ColorScheme={L['scheme']}

[kdeglobals][Icons]
Theme={L['icons']}

[kdeglobals][KDE]
widgetStyle=Breeze

[kwinrc][org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__{L['deco']}

[plasmarc][Theme]
name={L['theme']}

[ksplashrc][KSplash]
Engine=KSplashQML
Theme={L['id']}
''')
    w(f"{root}/contents/layouts/org.kde.plasma.desktop-layout.js", LAYOUT_JS)
    sp = f"{root}/contents/splash"
    w(f"{sp}/Splash.qml", qml("Splash.qml").replace("@BG@", L["bg"]).replace("@DARK@", "true" if L["dark"] else "false"))
    w(f"{sp}/KokoroBackground.qml", qml("KokoroBackground.qml"))
    render_png_assets(os.path.join(OUT, sp, "images"), L["dark"])

# ------------------------------------------------------------------ 7. SDDM login theme
print("SDDM theme ...")
sd = "SDDM/tomo-kokoro"
w(f"{sd}/Main.qml", qml("SddmMain.qml")); w(f"{sd}/KokoroBackground.qml", qml("KokoroBackground.qml"))
w(f"{sd}/theme.conf", "[General]\n# Mode: auto (follows the time of day) | light | dark\nMode=auto\nAnimate=true\n")
w(f"{sd}/metadata.desktop", f"[SddmGreeterTheme]\nName=Tomo Kokoro\nDescription=Animated Kokoro login screen for Tomo OS\nAuthor=Tomo OS\nCopyright=(c) Tomo OS\nLicense=MIT\nType=sddm-theme\nVersion=1.0\nWebsite=\nScreenshot=preview.png\nMainScript=Main.qml\nConfigFile=theme.conf\nTranslationsDirectory=translations\nTheme-Id=tomo-kokoro\nTheme-API=2.0\nQtVersion=6\n")
png(BR.logo_flat(), os.path.join(OUT, sd, "images", "logo.png"), 380) if os.makedirs(os.path.join(OUT, sd, "images"), exist_ok=True) is None else None
for n, (fg, fg2) in {"dark": ("#3E4863", "#6C7798"), "light": ("#E3E8F7", "#A9B3D6")}.items():
    png(BR.wordmark_svg(OS_NAME, OS_KANJI, fg, fg2, size=56, with_kanji=False), os.path.join(OUT, sd, "images", f"wordmark-{n}.png"))

# ------------------------------------------------------------------ 8. Plymouth boot splash (works the same under KDE)
print("plymouth ...")
import plymouth_theme
plymouth_theme.build(TMP, OS_NAME, OS_KANJI, f"{OS_NAME} boot splash")
shutil.copytree(os.path.join(TMP, "Plymouth"), os.path.join(OUT, "Plymouth"))
for f in os.listdir(TMP):
    if f.startswith("Preview-Splash"): shutil.copy(os.path.join(TMP, f), os.path.join(OUT, "Plymouth", f.replace("Preview-", "preview-")))

# ------------------------------------------------------------------ 9. installer scripts
# The package has exactly two maintained shell entry points. Copy those from
# the project root; do not regenerate legacy apply/install helper scripts.
print("installer scripts ...")
PROJECT_ROOT = os.path.dirname(HERE)
for script_name in ("install.sh", "uninstall.sh"):
    script_source = os.path.join(PROJECT_ROOT, script_name)
    if os.path.isfile(script_source):
        script_target = os.path.join(OUT, script_name)
        shutil.copy2(script_source, script_target)
        os.chmod(script_target, 0o755)

# ------------------------------------------------------------------ 10. previews (rendered offscreen with QtQuick)
def shot(qmlfile, out, w_=1280, h_=720, wait=1800, props=(), imports=()):
    cmd = [sys.executable, os.path.join(os.path.dirname(HERE), "tools", "qmlshot.py"), qmlfile, out, str(w_), str(h_), str(wait)]
    for i in imports: cmd += ["-I", i]
    for p in props: cmd += ["-P", p]
    return subprocess.run(cmd, capture_output=True, text=True)
pv = os.path.join(OUT, "Previews"); os.makedirs(pv, exist_ok=True)
if not args.no_previews:
    print("previews ...")
    try:
        import PySide6  # noqa
        # icons for the mock desktop
        idir = os.path.join(TMP, "qml", "icons"); os.makedirs(idir, exist_ok=True)
        for f in ("dolphin", "librewolf", "kate", "konsole", "krita", "okular", "ark", "spectacle", "start-here-kde", "keepassxc", "libreoffice-writer", "libreoffice-calc", "systemsettings"):
            for variant, th in (("", "Kokoro"),):
                src = os.path.join(OUT, "Icons", th, "scalable", "apps", f + ".svg")
                if os.path.exists(src): png(open(src).read(), os.path.join(idir, f + ".png"), 160)
        for f in os.listdir(Q):
            if f.endswith(".qml") and not f.startswith("_"): shutil.copy(os.path.join(Q, f), os.path.join(TMP, "qml", f))
        qd = os.path.join(TMP, "qml")
        for key, L in LNF.items():
            open(os.path.join(qd, f"_prev_{key}.qml"), "w").write(open(os.path.join(qd, "Preview.qml")).read().replace("property bool dark: false", f"property bool dark: {'true' if L['dark'] else 'false'}"))
            r = shot(os.path.join(qd, f"_prev_{key}.qml"), os.path.join(pv, f"desktop-{key}.png"), wait=900)
            shutil.copy(os.path.join(pv, f"desktop-{key}.png"), os.path.join(OUT, "LookAndFeel", L["id"], "contents", "previews")) if os.makedirs(os.path.join(OUT, "LookAndFeel", L["id"], "contents", "previews"), exist_ok=True) is None else None
            os.replace(os.path.join(OUT, "LookAndFeel", L["id"], "contents", "previews", f"desktop-{key}.png"), os.path.join(OUT, "LookAndFeel", L["id"], "contents", "previews", "preview.png"))
            sp = os.path.join(OUT, "LookAndFeel", L["id"], "contents", "splash", "Splash.qml")
            shot(sp, os.path.join(pv, f"splash-{key}.png"), wait=3200, props=("stage=3",))
            shutil.copy(os.path.join(pv, f"splash-{key}.png"), os.path.join(OUT, "LookAndFeel", L["id"], "contents", "previews", "splash.png"))
        sh = shot(os.path.join(OUT, "SDDM", "tomo-kokoro", "Main.qml"), os.path.join(pv, "login-sddm.png"), wait=1800)
        shutil.copy(os.path.join(pv, "login-sddm.png"), os.path.join(OUT, "SDDM", "tomo-kokoro", "preview.png"))
        # wallpaper plugin at four times of day
        stub = os.path.join(TMP, "stubs"); os.makedirs(os.path.join(stub, "org/kde/plasma/plasmoid"), exist_ok=True)
        open(os.path.join(stub, "org/kde/plasma/plasmoid/qmldir"), "w").write("module org.kde.plasma.plasmoid\nWallpaperItem 1.0 WallpaperItem.qml\n")
        open(os.path.join(stub, "org/kde/plasma/plasmoid/WallpaperItem.qml"), "w").write('import QtQuick\nItem { property var configuration: ({Mode: "auto", Animate: true, Intensity: 100}) }\n')
        ims = []
        for hr in (6, 12, 19, 23):
            f = os.path.join(qd, f"_bg{hr}.qml")
            open(f, "w").write(f'import QtQuick\nItem {{ width: 960; height: 540; KokoroBackground {{ anchors.fill: parent; timeOfDay: true; debugHour: {hr} }} }}\n')
            o = os.path.join(TMP, f"bg{hr}.png"); shot(f, o, 960, 540, 700); ims.append(Image.open(o).resize((640, 360)))
        sheet = Image.new("RGB", (1280, 720))
        for i, im in enumerate(ims): sheet.paste(im, ((i % 2) * 640, (i // 2) * 360))
        sheet.save(os.path.join(pv, "wallpaper-dynamic-6h-12h-19h-23h.png"))
        shutil.copy(os.path.join(pv, "wallpaper-dynamic-6h-12h-19h-23h.png"), os.path.join(OUT, "Wallpaper-Plugin", "org.kokoro.dynamic", "contents", "previews", "preview.png"))
    except ImportError:
        print("PySide6 not installed - skipping QML preview rendering")
if os.path.isdir(os.path.join(TMP, "..", "_prev")): pass
for f in os.listdir(OUT):
    pass
# icon sheets
for f in ("kde_icons_light.png", "kde_icons_dark.png"):
    if os.path.exists(os.path.join("/tmp", f)): shutil.copy(os.path.join("/tmp", f), os.path.join(pv, f.replace("kde_icons", "icons-kde")))
for f in os.listdir(os.path.join(OUT, "Branding", "tomo")):
    if f.startswith("PREVIEW"): shutil.copy(os.path.join(OUT, "Branding", "tomo", f), os.path.join(pv, f.replace("PREVIEW-logo", "logo-tomo")))
for f in os.listdir(os.path.join(OUT, "Branding", "kokoro")):
    if f.startswith("PREVIEW"): shutil.copy(os.path.join(OUT, "Branding", "kokoro", f), os.path.join(pv, f.replace("PREVIEW-logo", "logo-kokoro")))

# ------------------------------------------------------------------ 11. source + README
src = os.path.join(OUT, "source"); os.makedirs(os.path.join(src, "qml"))
for f in os.listdir(HERE):
    if f.endswith(".py"): shutil.copy(os.path.join(HERE, f), src)
for f in os.listdir(Q):
    if f.endswith(".qml") and not f.startswith("_"): shutil.copy(os.path.join(Q, f), os.path.join(src, "qml", f))
shutil.copytree(os.path.join(Q, "images"), os.path.join(src, "qml", "images"), dirs_exist_ok=True)
shutil.copytree(os.path.join(os.path.dirname(HERE), "tools"), os.path.join(src, "tools"), dirs_exist_ok=True)
readme_template = os.path.join(HERE, "README.template.md")
if os.path.isfile(readme_template):
    w("README.md", open(readme_template, encoding="utf-8").read())
elif os.path.isfile(os.path.join(PROJECT_ROOT, "README.md")):
    shutil.copy2(os.path.join(PROJECT_ROOT, "README.md"), os.path.join(OUT, "README.md"))

# ------------------------------------------------------------------ 12. validation
print("validating ...")
problems = []
for dp, _, fs in os.walk(OUT):
    for f in fs:
        p = os.path.join(dp, f)
        try:
            if f.endswith(".json"): json.load(open(p))
            elif f.endswith(".svg"): ET.parse(p)
            elif f.endswith((".colors", ".colorscheme")):
                c = configparser.RawConfigParser(); c.optionxform = str; c.read(p)
        except Exception as e:
            problems.append((p, str(e)))
print("validation problems:", problems if problems else "none")
try:
    import PySide6  # noqa
    for th in ("Kokoro", "Kokoro-Dark"):
        r = subprocess.run([sys.executable, os.path.join(os.path.dirname(HERE), "tools", "check_theme.py"), os.path.join(OUT, "PlasmaTheme", th)], capture_output=True, text=True)
        print("Qt 9-patch check", th, "->", r.stdout.strip().splitlines()[-1] if r.stdout.strip() else r.stderr[-200:])
    r = subprocess.run([sys.executable, os.path.join(os.path.dirname(HERE), "tools", "check_aurorae.py"), os.path.join(OUT, "Aurorae")], capture_output=True, text=True)
    print("Qt Aurorae check ->", r.stdout.strip().splitlines()[-1] if r.stdout.strip() else r.stderr[-200:])
    subprocess.run([sys.executable, os.path.join(os.path.dirname(HERE), "tools", "aurorae_mock.py"), os.path.join(OUT, "Aurorae"), os.path.join(OUT, "Previews", "window-decorations-all.png")], capture_output=True)
except ImportError:
    pass
shutil.rmtree(TMP, ignore_errors=True)
print("BUILD OK ->", OUT)
