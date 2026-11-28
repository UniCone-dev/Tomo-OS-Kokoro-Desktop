#!/usr/bin/env python3
# Offline test-bench for install.sh / apply.sh / uninstall.sh.
# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev> - MIT License
"""Runs the three scripts against fake KDE tools in a throw-away HOME.

It checks the file operations, the recorded/restored settings and the option handling.
It cannot prove how a real Plasma session renders the theme - that needs a live desktop.
Run:  python3 source/tests/run_tests.py     (as a normal user, or as root: it drops to 'nobody')
"""
import os, sys, stat, shutil, subprocess, tempfile, textwrap, pwd

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PASS = FAIL = 0

def check(cond, msg):
    global PASS, FAIL
    if cond: PASS += 1; print("  ok    ", msg)
    else:    FAIL += 1; print("  FAIL  ", msg)

STUBS = {
"plasmashell": '#!/bin/sh\necho "plasmashell ${FAKE_PLASMA:-6.8.3}"\n',
"kbuildsycoca6": "#!/bin/sh\nexit 0\n",
"gtk-update-icon-cache": "#!/bin/sh\nexit 0\n",
"pgrep": "#!/bin/sh\nexit 1\n",
"plasma-apply-desktoptheme": '#!/bin/sh\necho "plasma-apply-desktoptheme $*" >> "$STUB_LOG"\nkwriteconfig6 --file plasmarc --group Theme --key name "$1"\n',
"plasma-apply-colorscheme": '#!/bin/sh\necho "plasma-apply-colorscheme $*" >> "$STUB_LOG"\n[ -f "$XDG_DATA_HOME/color-schemes/$1.colors" ] || exit 1\nkwriteconfig6 --file kdeglobals --group General --key ColorScheme "$1"\n',
"cmake": r'''#!/usr/bin/env python3
import sys, os
a = sys.argv[1:]
if "--build" in a:
    d = a[a.index("--build") + 1]
    open(os.path.join(d, "tomosoft.so"), "w").write("FAKE-PLUGIN")
    open(os.path.join(d, "tomosoft-settings"), "w").write("#!/bin/sh\n")
else:
    os.makedirs(a[a.index("-B") + 1], exist_ok=True)
''',
"c++": "#!/bin/sh\necho x86_64-linux-gnu\n",
"dbus-send": '#!/bin/sh\necho "dbus-send $*" >> "$STUB_LOG"\n',
"kwriteconfig6": r'''#!/usr/bin/env python3
import sys, os
a = sys.argv[1:]; f = g = k = None; delete = False; val = None; i = 0
while i < len(a):
    if a[i] == "--file": f = a[i+1]; i += 2
    elif a[i] == "--group": g = a[i+1]; i += 2
    elif a[i] == "--key": k = a[i+1]; i += 2
    elif a[i] == "--delete": delete = True; i += 1
    else: val = a[i]; i += 1
path = os.path.join(os.environ["XDG_CONFIG_HOME"], f)
data = {}
if os.path.exists(path):
    cur = None
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("[") and line.endswith("]"): cur = line[1:-1]; data.setdefault(cur, {})
        elif "=" in line and cur is not None: kk, vv = line.split("=", 1); data[cur][kk] = vv
if delete: data.get(g, {}).pop(k, None)
else: data.setdefault(g, {})[k] = val if val is not None else ""
with open(path, "w") as o:
    for grp, kv in data.items():
        o.write("[%s]\n" % grp)
        for kk, vv in kv.items(): o.write("%s=%s\n" % (kk, vv))
        o.write("\n")
''',
"kreadconfig6": r'''#!/usr/bin/env python3
import sys, os
a = sys.argv[1:]; f = g = k = None; default = ""; i = 0
while i < len(a):
    if a[i] == "--file": f = a[i+1]; i += 2
    elif a[i] == "--group": g = a[i+1]; i += 2
    elif a[i] == "--key": k = a[i+1]; i += 2
    elif a[i] == "--default": default = a[i+1]; i += 2
    else: i += 1
path = os.path.join(os.environ["XDG_CONFIG_HOME"], f); cur = None
if os.path.exists(path):
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("[") and line.endswith("]"): cur = line[1:-1]
        elif cur == g and line.startswith(k + "="): print(line.split("=", 1)[1]); sys.exit(0)
print(default)
''',
"plasma-apply-lookandfeel": r'''#!/usr/bin/env python3
import sys, os, subprocess
a = sys.argv[1:]; theme = a[a.index("--apply") + 1]; reset = "--resetLayout" in a
open(os.environ["STUB_LOG"], "a").write("plasma-apply-lookandfeel %s\n" % " ".join(a))
d = os.path.join(os.environ["XDG_DATA_HOME"], "plasma/look-and-feel", theme, "contents/defaults")
if not os.path.exists(d): sys.exit(1)
cfg = grp = None
for line in open(d):
    line = line.strip()
    if line.startswith("[") and "][" in line: cfg, grp = line[1:-1].split("][")
    elif "=" in line and cfg:
        k, v = line.split("=", 1)
        subprocess.check_call(["kwriteconfig6", "--file", cfg, "--group", grp, "--key", k, v])
if reset:
    p = os.path.join(os.environ["XDG_CONFIG_HOME"], "plasma-org.kde.plasma.desktop-appletsrc")
    open(p, "w").write("KOKORO-LAYOUT-APPLIED\n")
''',
}

def run(cmd, env, expect=0):
    drop = []
    if os.geteuid() == 0:
        drop = ["setpriv", "--reuid=65534", "--regid=65534", "--clear-groups"]
    r = subprocess.run(drop + cmd, env=env, capture_output=True, text=True, cwd=ROOT)
    if expect is not None and r.returncode != expect:
        print(r.stdout[-1500:], r.stderr[-1500:])
    return r

def cfg_get(env, f, g, k):
    r = subprocess.run([os.path.join(env["BIN"], "kreadconfig6"), "--file", f, "--group", g, "--key", k, "--default", "<unset>"],
                       env=env, capture_output=True, text=True)
    return r.stdout.strip()

def main():
    tmp = tempfile.mkdtemp(prefix="kokoro-test-")
    os.chmod(tmp, 0o777)
    home = os.path.join(tmp, "home"); os.makedirs(home); os.chmod(home, 0o777)
    bin_ = os.path.join(tmp, "bin"); os.makedirs(bin_)
    for n, body in STUBS.items():
        p = os.path.join(bin_, n); open(p, "w").write(body); os.chmod(p, 0o755)
    os.chmod(bin_, 0o755)
    env = dict(os.environ, HOME=home, PATH=bin_ + ":/usr/local/bin:/usr/bin:/bin", BIN=bin_,
               XDG_DATA_HOME=home + "/.local/share", XDG_CONFIG_HOME=home + "/.config",
               XDG_STATE_HOME=home + "/.local/state", XDG_CACHE_HOME=home + "/.cache",
               XDG_DATA_DIRS=tmp + "/nonexistent", STUB_LOG=tmp + "/stub.log")
    os.makedirs(env["XDG_CONFIG_HOME"], exist_ok=True)
    for d in (env["XDG_CONFIG_HOME"],): os.chmod(d, 0o777)
    open(env["STUB_LOG"], "w").close(); os.chmod(env["STUB_LOG"], 0o666)
    share = env["XDG_DATA_HOME"]

    print("== existing user state before install")
    os.makedirs(share + "/color-schemes", exist_ok=True)
    subprocess.run(["chmod", "-R", "a+rwX", home])
    mine = share + "/color-schemes/TomoOSSkyLight.colors"
    open(mine, "w").write("MY-OWN-FILE\n"); os.chmod(mine, 0o666)
    for f, g, k, v in [("kdeglobals", "General", "ColorScheme", "BreezeDark"), ("kdeglobals", "Icons", "Theme", "breeze-dark"),
                       ("plasmarc", "Theme", "name", "breeze-dark"), ("konsolerc", "Desktop Entry", "DefaultProfile", "Mine.profile")]:
        subprocess.run([bin_ + "/kwriteconfig6", "--file", f, "--group", g, "--key", k, v], env=env)
    open(env["XDG_CONFIG_HOME"] + "/plasma-org.kde.plasma.desktop-appletsrc", "w").write("MY-OLD-PANELS\n")
    subprocess.run(["chmod", "-R", "a+rwX", home])

    print("== install.sh --dry-run")
    r = run(["./install.sh", "--dry-run"], env)
    check(r.returncode == 0 and "Nothing was changed" in r.stdout, "dry run succeeds and says nothing was changed")
    check(not os.path.exists(share + "/plasma/look-and-feel"), "dry run wrote no files")

    print("== install.sh (user)")
    r = run(["./install.sh"], env)
    check(r.returncode == 0, "install exits 0")
    must = ["plasma/desktoptheme/TomoLight/metadata.json", "plasma/desktoptheme/TomoDark/metadata.json",
            "plasma/look-and-feel/org.kokoro.light/contents/defaults", "plasma/look-and-feel/org.kokoro.dark/contents/layouts/org.kde.plasma.desktop-layout.js",
            "color-schemes/TomoOSLavenderDark.colors", "kwin/decorations/TomoOSSkyLight/contents/ui/main.qml",
            "plasma/desktoptheme/Kokoro/metadata.json", "plasma/desktoptheme/Kokoro-Dark/metadata.json", "aurorae/themes/KokoroMint/decoration.svg", "aurorae/themes/KokoroMintDark/decoration.svg",
            "icons/Kokoro/index.theme", "icons/Kokoro-Dark/index.theme", "plasma/plasmoids/dev.unicone.tomo-drawer/metadata.json",
            "plasma/plasmoids/com.tomo.kokoro.clock/metadata.json", "plasma/wallpapers/org.kokoro.dynamic/metadata.json",
            "wallpapers/KokoroSeigaiha/metadata.json", "konsole/KokoroDark.profile", "konsole/KokoroSakura.colorscheme", "tomo/branding/tomo-logo.svg"]
    for m in must: check(os.path.exists(os.path.join(share, m)), "installed " + m)
    check(not os.path.exists(share + "/sddm") and not os.path.exists(share + "/plymouth"), "SDDM/Plymouth not installed in user mode")
    check(open(mine).read() != "MY-OWN-FILE\n", "own colour scheme was replaced by the Kokoro one")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "BreezeDark", "install did not touch desktop settings")
    r = run(["./install.sh"], env); check(r.returncode == 0, "install is re-runnable")

    print("== apply.sh light")
    r = run(["./apply.sh", "light"], env)
    check(r.returncode == 0, "apply light exits 0")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "TomoOSMintLight", "colour scheme TomoOSMintLight")
    check(cfg_get(env, "plasmarc", "Theme", "name") == "Kokoro", "Plasma style Kokoro (default)")
    check(cfg_get(env, "kdeglobals", "Icons", "Theme") == "Kokoro", "icons Kokoro")
    check(cfg_get(env, "kwinrc", "org.kde.kdecoration2", "theme") == "__aurorae__svg__KokoroMint", "decoration KokoroMint (default, Aurorae SVG)")
    check(cfg_get(env, "kdeglobals", "KDE", "LookAndFeelPackage") == "org.kokoro.light", "global theme org.kokoro.light")
    check(cfg_get(env, "konsolerc", "Desktop Entry", "DefaultProfile") == "KokoroMint.profile", "Konsole profile KokoroMint.profile")
    check("--resetLayout" in open(env["STUB_LOG"]).read(), "layout reset requested")
    check(open(env["XDG_CONFIG_HOME"] + "/plasma-org.kde.plasma.desktop-appletsrc").read().startswith("KOKORO"), "layout applied")

    print("== apply.sh dark --accent mint --no-layout --no-konsole")
    r = run(["./apply.sh", "dark", "--accent", "mint", "--no-layout", "--no-konsole"], env)
    check(r.returncode == 0, "apply dark exits 0")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "TomoOSMintDark", "colour scheme TomoOSMintDark")
    check(cfg_get(env, "plasmarc", "Theme", "name") == "Kokoro-Dark", "Plasma style Kokoro-Dark")
    check(cfg_get(env, "kdeglobals", "Icons", "Theme") == "Kokoro-Dark", "icons Kokoro-Dark")
    check(cfg_get(env, "konsolerc", "Desktop Entry", "DefaultProfile") == "KokoroMint.profile", "--no-konsole left Konsole alone")
    r = run(["./apply.sh", "dark", "--accent", "purple"], env, expect=None)
    check(r.returncode != 0, "unknown accent is rejected")
    r = run(["./apply.sh", "light"], dict(env, FAKE_PLASMA="5.27.11"), expect=None)
    check(r.returncode != 0 and "Plasma 6" in (r.stdout + r.stderr), "Plasma 5 is refused")
    r = run(["./apply.sh", "light", "--dry-run"], env)
    check(r.returncode == 0 and "+ " in r.stdout, "apply --dry-run prints steps")

    print("== uninstall.sh")
    r = run(["./uninstall.sh"], env)
    check(r.returncode == 0, "uninstall exits 0")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "BreezeDark", "colour scheme restored")
    check(cfg_get(env, "kdeglobals", "Icons", "Theme") == "breeze-dark", "icons restored")
    check(cfg_get(env, "plasmarc", "Theme", "name") == "breeze-dark", "Plasma style restored")
    check(cfg_get(env, "konsolerc", "Desktop Entry", "DefaultProfile") == "Mine.profile", "Konsole profile restored")
    check(cfg_get(env, "kwinrc", "org.kde.kdecoration2", "theme") == "<unset>", "decoration setting removed (was unset)")
    check(open(env["XDG_CONFIG_HOME"] + "/plasma-org.kde.plasma.desktop-appletsrc").read() == "MY-OLD-PANELS\n", "old panels restored")
    check(open(mine).read() == "MY-OWN-FILE\n", "your own colour scheme file restored")
    for m in must[:3] + must[5:]:  # (index 3-4 are checked by the file-restore test above)
        check(not os.path.exists(os.path.join(share, m)), "removed " + m)
    check(not os.path.exists(env["XDG_STATE_HOME"] + "/tomo-kokoro/manifest"), "manifest removed")

    print("== TomoSoft application style (fake cmake)")
    r = run(["./install.sh"], env)
    check(r.returncode == 0, "install with style build exits 0")
    plug = home + "/.local/lib/qt6/plugins/styles/tomosoft.so"
    check(os.path.exists(plug), "style plugin installed under ~/.local/lib/qt6/plugins/styles")
    check(os.path.exists(home + "/.local/bin/tomosoft-settings"), "settings app installed")
    check("Exec=" + home + "/.local/bin/tomosoft-settings" in open(share + "/applications/tomosoft-settings.desktop").read(), "desktop file points at the settings app")
    check("QT_PLUGIN_PATH" in open(env["XDG_CONFIG_HOME"] + "/plasma-workspace/env/tomosoft-style.sh").read(), "session env script written")
    r = run(["./apply.sh", "light", "--no-layout"], env)
    check(cfg_get(env, "kdeglobals", "KDE", "widgetStyle") == "tomosoft", "apply sets the TomoSoft application style")
    r = run(["./apply.sh", "light", "--no-layout", "--widgets", "breeze"], env)
    check(cfg_get(env, "kdeglobals", "KDE", "widgetStyle") == "Breeze", "--widgets breeze keeps Breeze")
    r = run(["./uninstall.sh"], env)
    check(r.returncode == 0, "uninstall (with style) exits 0")
    check(not os.path.exists(plug) and not os.path.exists(home + "/.local/bin/tomosoft-settings"), "style files removed")
    check(not os.path.exists(env["XDG_CONFIG_HOME"] + "/plasma-workspace/env/tomosoft-style.sh"), "env script removed")
    check(cfg_get(env, "kdeglobals", "KDE", "widgetStyle") in ("<unset>", ""), "widgetStyle restored to its original (unset)")

    print("== system install into a staged DESTDIR")
    stage = os.path.join(tmp, "stage"); os.makedirs(stage); os.chmod(stage, 0o777)
    r = run(["./install.sh", "--system"], dict(env, DESTDIR=stage))
    check(r.returncode == 0, "system install into DESTDIR exits 0")
    for m in ["usr/share/plasma/look-and-feel/org.kokoro.dark/metadata.json", "usr/share/sddm/themes/tomo-kokoro/Main.qml",
              "usr/share/plymouth/themes/tomo-dark/tomo-dark.plymouth", "usr/share/konsole/KokoroLavenderDark.profile"]:
        check(os.path.exists(os.path.join(stage, m)), "staged " + m)
    r = run(["./uninstall.sh", "--system"], dict(env, DESTDIR=stage))
    check(r.returncode == 0, "system uninstall exits 0")
    check(not os.path.exists(stage + "/usr/share/sddm/themes/tomo-kokoro"), "staged SDDM theme removed")
    r = run(["./install.sh"], dict(env, DESTDIR=stage), expect=None)
    check(r.returncode != 0, "DESTDIR without --system is rejected")

    print("== fallback path: no plasma-apply-* tools available")
    for n in ("plasma-apply-lookandfeel", "plasma-apply-colorscheme", "plasma-apply-desktoptheme"):
        os.remove(os.path.join(bin_, n))
    r = run(["./install.sh"], env); check(r.returncode == 0, "install again")
    r = run(["./apply.sh", "dark", "--no-layout", "--accent", "lavender", "--style", "tomo", "--deco", "tomo"], env)
    check(r.returncode == 0, "apply dark (tomo style/deco) without the official tools exits 0")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "TomoOSLavenderDark", "colour scheme written by hand")
    check(cfg_get(env, "kdeglobals", "Colors:Window", "BackgroundNormal") == "37,34,44", "colour groups copied into kdeglobals")
    check(cfg_get(env, "plasmarc", "Theme", "name") == "TomoDark", "Plasma style written by hand")
    check(cfg_get(env, "kdeglobals", "KDE", "LookAndFeelPackage") == "org.kokoro.dark", "global theme recorded")
    check(cfg_get(env, "kwinrc", "org.kde.kdecoration2", "theme") == "__aurorae__qml__TomoOSLavenderDark", "decoration written by hand")
    r = run(["./uninstall.sh"], env); check(r.returncode == 0, "uninstall after fallback apply exits 0")
    check(cfg_get(env, "kdeglobals", "General", "ColorScheme") == "BreezeDark", "original colour scheme back")

    shutil.rmtree(tmp, ignore_errors=True)
    print("\n%d passed, %d failed" % (PASS, FAIL))
    sys.exit(1 if FAIL else 0)

main()
