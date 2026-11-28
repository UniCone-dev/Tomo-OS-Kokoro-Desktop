#!/usr/bin/env bash
# Tomo OS - Kokoro Desktop :: apply.sh
#
# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
# SPDX-License-Identifier: MIT
#
# Switches the running KDE Plasma 6 desktop to the Tomo / Kokoro look:
# global theme, Plasma style, colour scheme, window decoration, icons, splash,
# Konsole skin and (unless --no-layout) the reference desktop layout.
# Run installer/install.sh first. Your previous settings are recorded so that
# ./uninstall.sh can put them back.
#
#   ./apply.sh light | dark  [--accent sky|mint|sakura|lavender|gray]
#                            [--style tomo] [--deco kokoroaurora]
#                            [--no-layout] [--no-konsole] [--no-wallpaper] [--no-restart] [--dry-run]
set -Eeuo pipefail
IFS=$'\n\t'

MODE='light'
ACCENT=''
STYLE='tomo'
DECOSET='kokoroaurora'
WIDGETS='tomosoft'
LAYOUT=1
WALLPAPER=1
KONSOLE=1
RESTART=1
DRY=0

usage() {
    cat <<'USAGE'
Tomo OS - Kokoro Desktop :: apply.sh   (MIT License, UniCone-dev)

Usage:
  ./apply.sh [light|dark] [options]

  light | dark        Which Tomo global theme to apply (default: light)
  --accent NAME       sky | mint | sakura | lavender | gray
                      (default: mint for Light, sky for Dark)
  --style tomo        Plasma style: Tomo Light / Tomo Dark (default)
  --widgets tomosoft|breeze  Application (widget) style: TomoSoft soft neumorphic (default, when
                      built by install.sh) or Breeze
  --deco kokoroaurora Window decoration: Kokoro Aurora v2.3 (default)
  --no-layout         Keep your panels and desktop widgets (appearance only)
  --no-konsole        Do not change the default Konsole profile
  --no-wallpaper      Keep your current wallpaper (default: Tomo Fuji Sakura Day / Night)
  --no-restart        Do not restart plasmashell / KWin afterwards
  --dry-run           Print every step, change nothing
  -h, --help          This help

By default the Kokoro layout is applied: floating top bar, floating bottom dock with
the Tomo Drawer, and the Clock / Weather / Notes / Photo Frame widgets. That REPLACES
your current panels; the old panel/widget config is saved first and ./uninstall.sh
restores it. Works with KDE Plasma 6.0 and every newer 6.x release.
USAGE
}

die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '[Tomo] %s\n' "$*"; }
warn() { printf '[Tomo] WARNING: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

while (( $# )); do
    case "$1" in
        light|Light|LIGHT) MODE=light ;;
        dark|Dark|DARK)    MODE=dark ;;
        --accent)          shift; [[ $# -gt 0 ]] || die '--accent needs a value.'; ACCENT="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" ;;
        --accent=*)        ACCENT="$(printf '%s' "${1#--accent=}" | tr '[:upper:]' '[:lower:]')" ;;
        --style)           shift; [[ $# -gt 0 ]] || die '--style needs tomo.'; STYLE="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" ;;
        --deco)            shift; [[ $# -gt 0 ]] || die '--deco needs kokoroaurora.'; DECOSET="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" ;;
        --widgets)         shift; [[ $# -gt 0 ]] || die '--widgets needs tomosoft or breeze.'; WIDGETS="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" ;;
        --no-layout)       LAYOUT=0 ;;
        --no-konsole)      KONSOLE=0 ;;
        --no-wallpaper)    WALLPAPER=0 ;;
        --no-restart)      RESTART=0 ;;
        --dry-run)         DRY=1 ;;
        -h|--help)         usage; exit 0 ;;
        *) die "Unknown option: $1 (see --help)." ;;
    esac
    shift
done

[[ "$EUID" -ne 0 ]] || die 'Run apply.sh as your normal user, not with sudo (it changes your own desktop settings).'
[[ -n "${HOME:-}" && -d "$HOME" ]] || die 'Cannot determine the home directory.'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HERE="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/tomo-kokoro"
APPLIED="$STATE/applied"

# ------------------------------------------------------------------ names for this run
[[ -n "$ACCENT" ]] || { [[ "$MODE" == dark ]] && ACCENT=sky || ACCENT=mint; }
case "$STYLE" in tomo) ;; *) die "Unknown style '$STYLE'. Only tomo is shipped in this release." ;; esac
case "$WIDGETS" in tomosoft|breeze) ;; *) die "Unknown widgets style '$WIDGETS'. Use tomosoft or breeze." ;; esac
case "$DECOSET" in kokoroaurora) ;; *) die "Unknown deco '$DECOSET'. Only kokoroaurora is targeted." ;; esac
case "$ACCENT" in
    sky) ACC=Sky ;; mint) ACC=Mint ;; sakura) ACC=Sakura ;; lavender) ACC=Lavender ;; gray|grey) ACC=Gray ;;
    *) die "Unknown accent '$ACCENT'. Use: sky, mint, sakura, lavender, gray." ;;
esac
if [[ "$MODE" == dark ]]; then CAP=Dark; else CAP=Light; fi
LNF="org.tomo.$MODE"
SCHEME="TomoOS${ACC}${CAP}"
if [[ "$MODE" == dark ]]; then ICONS=Kokoro-Dark; else ICONS=Kokoro; fi
if [[ "$MODE" == dark ]]; then PSTYLE=TomoDark; else PSTYLE=TomoLight; fi
# The intended replacement decoration is the unified Kokoro Aurora QML package.
DECO=kwin4_decoration_qml_kokoroaurora
DECO_KIND=qml
DECO_PATH="kwin/decorations/$DECO/metadata.json"
DECO_MAIN="kwin/decorations/$DECO/contents/ui/main.qml"
DECO_CONFIG="kwin/decorations/$DECO/contents/ui/config.ui"
if [[ "$ACC" == Gray ]]; then KACC=''; else KACC="$ACC"; fi          # Konsole base profile = plain "Kokoro"
if [[ "$MODE" == dark ]]; then KPROFILE="Kokoro${KACC}Dark.profile"; else KPROFILE="Kokoro${KACC}.profile"; fi

# ------------------------------------------------------------------ runner (honours --dry-run)
run() {
    if [[ "$DRY" -eq 1 ]]; then printf '  + %s\n' "$*"; return 0; fi
    "$@"
}
quiet() {
    if [[ "$DRY" -eq 1 ]]; then printf '  + %s\n' "$*"; return 0; fi
    "$@" >/dev/null 2>&1
}

# ------------------------------------------------------------------ Plasma version (6.0 .. latest)
PLASMA_VERSION=''
if have plasmashell; then
    PLASMA_VERSION="$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1 || true)"
fi
if [[ -n "$PLASMA_VERSION" ]]; then
    (( ${PLASMA_VERSION%%.*} >= 6 )) || die "Detected Plasma $PLASMA_VERSION. Kokoro needs Plasma 6.0 or newer."
    info "KDE Plasma $PLASMA_VERSION detected."
else
    warn 'plasmashell not found; continuing with configuration writes only.'
fi
have kwriteconfig6 && have kreadconfig6 || die 'kwriteconfig6 / kreadconfig6 not found. Install the KDE Frameworks 6 config tools (package: kf6-kconfig-bin / libkf6config-bin).'

# ------------------------------------------------------------------ is everything installed?
DATA_DIRS="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
find_asset() {            # find_asset <relative path>  -> prints first existing absolute path
    local d
    local IFS=':'
    for d in $DATA_DIRS; do
        [[ -e "$d/$1" ]] && { printf '%s\n' "$d/$1"; return 0; }
    done
    return 1
}
find_asset "plasma/look-and-feel/$LNF/metadata.json" >/dev/null || die "Global theme $LNF is not installed. Run installer/install.sh first."
find_asset "plasma/desktoptheme/$PSTYLE/metadata.json" >/dev/null || die "Plasma style $PSTYLE is not installed. Run installer/install.sh first."
SCHEME_FILE="$(find_asset "color-schemes/$SCHEME.colors" || true)"
[[ -n "$SCHEME_FILE" ]] || die "Colour scheme $SCHEME is not installed. Run installer/install.sh first."
DECO_AVAILABLE=0
if find_asset "$DECO_PATH" >/dev/null && find_asset "$DECO_MAIN" >/dev/null && find_asset "$DECO_CONFIG" >/dev/null; then
    DECO_AVAILABLE=1
else
    warn 'Kokoro Aurora is not installed or is incomplete (metadata.json / main.qml / config.ui missing). The current window decoration will be left unchanged.'
fi

# ------------------------------------------------------------------ remember the previous state (first apply only)
SETTINGS=(
    "kdeglobals|General|ColorScheme"
    "kdeglobals|Icons|Theme"
    "kdeglobals|KDE|widgetStyle"
    "kdeglobals|KDE|LookAndFeelPackage"
    "kdeglobals|KDE|DefaultLightLookAndFeel"
    "kdeglobals|KDE|DefaultDarkLookAndFeel"
    "plasmarc|Theme|name"
    "kwinrc|org.kde.kdecoration2|library"
    "kwinrc|org.kde.kdecoration2|theme"
    "kwinrc|org.kde.kdecoration2|ButtonsOnLeft"
    "kwinrc|org.kde.kdecoration2|ButtonsOnRight"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|Palette"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|Appearance"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|CornerRadius"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|TitlebarHeight"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|BorderWidth"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|TitleAlignment"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|TitleFontSize"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|TitlePadding"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|HeaderStyle"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|HeaderOpacity"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|BodyOpacity"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|ButtonSize"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|ButtonIconSize"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|ButtonSpacing"
    "auroraerc|kwin4_decoration_qml_kokoroaurora|InactiveDim"
    "ksplashrc|KSplash|Engine"
    "ksplashrc|KSplash|Theme"
    "kcminputrc|Mouse|cursorTheme"
    "konsolerc|Desktop Entry|DefaultProfile"
)
snapshot_previous() {
    local rec="$APPLIED/previous-settings" item f g k v
    [[ -f "$rec" ]] && { info 'Earlier settings were already recorded; keeping that original snapshot.'; return 0; }
    mkdir -p -- "$APPLIED"
    : > "$rec"
    for item in "${SETTINGS[@]}"; do
        IFS='|' read -r f g k <<<"$item"
        v="$(kreadconfig6 --file "$f" --group "$g" --key "$k" --default '__UNSET__' 2>/dev/null || printf '__UNSET__')"
        printf '%s|%s|%s|%s\n' "$f" "$g" "$k" "$v" >> "$rec"
    done
    local rc="$CONFIG/plasma-org.kde.plasma.desktop-appletsrc"
    mkdir -p -- "$APPLIED/layout-backup"
    if [[ -f "$rc" ]]; then
        cp -a -- "$rc" "$APPLIED/layout-backup/plasma-org.kde.plasma.desktop-appletsrc"
        printf 'present\n' > "$APPLIED/layout-backup/state"
    else
        printf 'absent\n' > "$APPLIED/layout-backup/state"
    fi
    info "Previous settings saved to $APPLIED"
}

# ------------------------------------------------------------------ helpers around the KDE tools
kw() { quiet kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }

dbus_session() { have dbus-send && [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; }

reload_kwin() {
    if have qdbus6;        then quiet qdbus6 org.kde.KWin /KWin reconfigure || true
    elif have qdbus-qt6;   then quiet qdbus-qt6 org.kde.KWin /KWin reconfigure || true
    elif dbus_session;     then quiet dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure || true
    fi
}

plasma_session_running() { pgrep -x plasmashell >/dev/null 2>&1; }

eval_plasma_script() {    # eval_plasma_script <javascript>
    local js="$1"
    if   have qdbus6;      then run qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js"
    elif have qdbus-qt6;   then run qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js"
    elif dbus_session;     then run dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "string:$js"
    else return 1
    fi
}

apply_scheme_by_hand() {  # copies the colour groups of a .colors file into kdeglobals (no plasma-apply-colorscheme)
    local file="$1" id="$2" group='' line key val
    while IFS= read -r line || [[ -n "$line" ]]; do
        case "$line" in
            '['*']') group="${line#[}"; group="${group%]}" ;;
            ''|'#'*|';'*) ;;
            *=*) key="${line%%=*}"; val="${line#*=}"
                 [[ -n "$group" && "$group" != "General" ]] && kw kdeglobals "$group" "$key" "$val" ;;
        esac
    done < "$file"
    kw kdeglobals General ColorScheme "$id"
}

apply_defaults_by_hand() { # parse a look-and-feel "defaults" file ( [file][group] + key=value )
    local file="$1" cfg='' grp='' line key val
    while IFS= read -r line || [[ -n "$line" ]]; do
        case "$line" in
            '[ '*) ;;
            '['*']['*']') cfg="${line#[}"; cfg="${cfg%%]*}"; grp="${line#*][}"; grp="${grp%]}" ;;
            ''|'#'*) ;;
            *=*) key="${line%%=*}"; val="${line#*=}"; [[ -n "$cfg" ]] && kw "$cfg" "$grp" "$key" "$val" ;;
        esac
    done < "$file"
}

change_icons() {
    local c cand=''
    for c in /usr/libexec/plasma-changeicons /usr/lib/libexec/plasma-changeicons /usr/lib64/libexec/plasma-changeicons \
             /usr/lib/*/libexec/plasma-changeicons; do
        [[ -x "$c" ]] && { cand="$c"; break; }
    done
    if [[ -n "$cand" ]]; then
        quiet "$cand" "$1" || true
    else
        kw kdeglobals Icons Theme "$1"
        dbus_session && quiet dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:4 int32:0 || true
    fi
}

# ------------------------------------------------------------------ go
info "Applying Tomo $MODE with the ${ACC} accent ($( [[ $LAYOUT -eq 1 ]] && echo 'with layout' || echo 'appearance only' ))."
if [[ "$DRY" -eq 0 ]]; then snapshot_previous; fi

# 1) Global theme (+ layout). The official tool does all of it, including live reload.
LNF_DONE=0
if have plasma-apply-lookandfeel; then
    if [[ "$LAYOUT" -eq 1 ]]; then
        if quiet plasma-apply-lookandfeel --apply "$LNF" --resetLayout; then LNF_DONE=1; fi
    else
        if quiet plasma-apply-lookandfeel --apply "$LNF"; then LNF_DONE=1; fi
    fi
    [[ "$LNF_DONE" -eq 1 || "$DRY" -eq 1 ]] || warn 'plasma-apply-lookandfeel failed (not inside a Plasma session?); writing the settings directly.'
fi
LNF_DIR="$(find_asset "plasma/look-and-feel/$LNF" || true)"
if [[ "$LNF_DONE" -eq 0 && "$DRY" -eq 0 && -f "$LNF_DIR/contents/defaults" ]]; then
    apply_defaults_by_hand "$LNF_DIR/contents/defaults"
    kw kdeglobals KDE LookAndFeelPackage "$LNF"
fi
[[ "$DRY" -eq 1 ]] && info "would apply global theme $LNF"

# 2) Components, explicitly, so every Plasma 6 release ends in the same state (and accents work)
if have plasma-apply-colorscheme; then
    quiet plasma-apply-colorscheme "$SCHEME" || { [[ "$DRY" -eq 1 ]] || apply_scheme_by_hand "$SCHEME_FILE" "$SCHEME"; }
else
    [[ "$DRY" -eq 1 ]] || apply_scheme_by_hand "$SCHEME_FILE" "$SCHEME"
fi
if have plasma-apply-desktoptheme; then
    quiet plasma-apply-desktoptheme "$PSTYLE" || kw plasmarc Theme name "$PSTYLE"
else
    kw plasmarc Theme name "$PSTYLE"
fi
change_icons "$ICONS"
kw kdeglobals KDE LookAndFeelPackage "$LNF"
# Plasma 6.5+ can switch light/dark automatically; harmless keys on older releases.
kw kdeglobals KDE DefaultLightLookAndFeel org.tomo.light
kw kdeglobals KDE DefaultDarkLookAndFeel  org.tomo.dark

# 2b) Application (widget) style: TomoSoft when its plugin is installed, otherwise Breeze
style_plugin_found() {
    local f d
    local IFS=':'
    for d in "$HOME/.local/lib/qt6/plugins" ${QT_PLUGIN_PATH:-} /usr/lib/qt6/plugins /usr/lib64/qt6/plugins; do
        [[ -f "$d/styles/tomosoft.so" ]] && return 0
    done
    for f in /usr/lib/*/qt6/plugins/styles/tomosoft.so; do
        [[ -f "$f" ]] && return 0
    done
    return 1
}
WSTYLE=Breeze
if [[ "$WIDGETS" == tomosoft ]]; then
    if style_plugin_found; then
        WSTYLE=tomosoft
    else
        warn 'The TomoSoft application style is not installed (it is compiled by install.sh and needs Qt6 dev files).'
        warn '  sudo apt install build-essential cmake qt6-base-dev ; ./install.sh   - keeping Breeze for now.'
    fi
fi
kw kdeglobals KDE widgetStyle "$WSTYLE"

# 3) Window decoration (Kokoro Aurora QML).  Never set a non-existent plugin ID.
if [[ "$DECO_AVAILABLE" -eq 1 ]]; then
    kw kwinrc org.kde.kdecoration2 library org.kde.kwin.aurorae
    kw kwinrc org.kde.kdecoration2 theme "__aurorae__qml__$DECO"
    kw kwinrc org.kde.kdecoration2 ButtonsOnLeft "M"
    kw kwinrc org.kde.kdecoration2 ButtonsOnRight "SIX"
    # Screenshot-based Aurora defaults from the supplied screenshots.
    AURORA_GROUP=kwin4_decoration_qml_kokoroaurora
    kw auroraerc "$AURORA_GROUP" Palette Mint
    kw auroraerc "$AURORA_GROUP" Appearance Auto      # v2.3: follows the colour scheme, Light or Dark
    kw auroraerc "$AURORA_GROUP" CornerRadius 18
    kw auroraerc "$AURORA_GROUP" TitlebarHeight 40
    kw auroraerc "$AURORA_GROUP" BorderWidth 8
    kw auroraerc "$AURORA_GROUP" TitleAlignment Left
    kw auroraerc "$AURORA_GROUP" TitleFontSize 9
    kw auroraerc "$AURORA_GROUP" TitlePadding 9
    kw auroraerc "$AURORA_GROUP" HeaderStyle Gradient
    kw auroraerc "$AURORA_GROUP" HeaderOpacity 100
    kw auroraerc "$AURORA_GROUP" BodyOpacity 92
    kw auroraerc "$AURORA_GROUP" ButtonSize 30
    kw auroraerc "$AURORA_GROUP" ButtonIconSize 35
    kw auroraerc "$AURORA_GROUP" ButtonSpacing 3
    kw auroraerc "$AURORA_GROUP" InactiveDim 40
    [[ "$DRY" -eq 1 ]] || reload_kwin
fi

# 3b) Wallpaper that belongs to the global theme (Fuji Sakura Day / Night).
#     The layout script sets it too; this also covers --no-layout and older plasmashell builds.
if [[ "$WALLPAPER" -eq 1 ]]; then
    if [[ "$MODE" == dark ]]; then WP_ID=TomoFujiSakuraNight; else WP_ID=TomoFujiSakuraDay; fi
    WP_FILE="$(find_asset "wallpapers/$WP_ID/contents/images" || true)"
    if [[ -n "$WP_FILE" ]]; then WP_FILE="$(ls -S -- "$WP_FILE"/*.png 2>/dev/null | head -n 1 || true)"; fi
    if [[ -n "$WP_FILE" ]] && have plasma-apply-wallpaperimage; then
        quiet plasma-apply-wallpaperimage "$WP_FILE" || warn 'Could not set the wallpaper automatically; pick it in System Settings > Wallpaper.'
        info "Wallpaper: $WP_ID"
    elif [[ -z "$WP_FILE" ]]; then
        warn "Wallpaper $WP_ID is not installed; run installer/install.sh again."
    fi
fi

# 4) Konsole skin
if [[ "$KONSOLE" -eq 1 ]]; then
    if find_asset "konsole/$KPROFILE" >/dev/null; then
        kw konsolerc "Desktop Entry" DefaultProfile "$KPROFILE"
        info "Konsole default profile: $KPROFILE (new windows pick it up)."
    else
        warn "Konsole profile $KPROFILE not installed; Konsole is unchanged."
    fi
fi

# 5) Layout fallback: if the official tool could not do it, run the layout script in plasmashell
if [[ "$LAYOUT" -eq 1 && "$LNF_DONE" -eq 0 && "$DRY" -eq 0 ]]; then
    LAYOUT_JS="$LNF_DIR/contents/layouts/org.kde.plasma.desktop-layout.js"
    if [[ -f "$LAYOUT_JS" ]] && plasma_session_running; then
        CLEAR='var ps = panels(); for (var i = 0; i < ps.length; i++) { ps[i].remove(); }
var dsk = desktops(); for (var j = 0; j < dsk.length; j++) { var ws = dsk[j].widgets(); for (var k = 0; k < ws.length; k++) { ws[k].remove(); } }
'
        if eval_plasma_script "${CLEAR}$(cat -- "$LAYOUT_JS")" >/dev/null 2>&1; then
            info 'Layout applied through plasmashell.'
        else
            warn 'Could not reach plasmashell over D-Bus; log out and in again, then re-run ./apply.sh.'
        fi
    else
        warn 'No running plasmashell found; the layout will be used the next time you apply it inside a Plasma session.'
    fi
elif [[ "$LAYOUT" -eq 1 && "$DRY" -eq 1 ]]; then
    info 'would apply the Kokoro desktop layout (panels + widgets)'
fi

# 6) Clean caches, restart what is needed
if [[ "$DRY" -eq 0 ]]; then
    CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
    rm -f -- "$CACHE"/plasma-svgelements-Tomo* "$CACHE"/plasma_theme_Tomo* 2>/dev/null || true
    mkdir -p -- "$APPLIED"
    # Sticky marker: once the layout has been replaced, uninstall.sh must restore the old one,
    # even if a later apply.sh run used --no-layout.
    [[ "$LAYOUT" -eq 1 ]] && touch "$APPLIED/layout-applied"
    printf 'mode=%s\naccent=%s\nlayout=%s\nkonsole=%s\nplasma=%s\n' "$MODE" "$ACCENT" "$LAYOUT" "$KONSOLE" "${PLASMA_VERSION:-unknown}" > "$APPLIED/last-apply"
fi
if [[ "$RESTART" -eq 1 && "$DRY" -eq 0 ]] && plasma_session_running; then
    if [[ "$LNF_DONE" -eq 0 ]]; then
        info 'Restarting plasmashell so the new style is loaded...'
        if have systemctl && systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
            systemctl --user restart plasma-plasmashell.service || true
        elif have kquitapp6 && have kstart; then
            kquitapp6 plasmashell >/dev/null 2>&1 || true
            sleep 1
            (kstart plasmashell >/dev/null 2>&1 &) || true
        else
            warn 'Please log out and back in to finish applying the theme.'
        fi
    fi
fi

# 7) Make sure nothing replaced our choices while Plasma was reloading (some releases apply the
#    global theme asynchronously and could leave a different style or title-bar theme behind).
if [[ "$DRY" -eq 0 ]]; then
    [[ "$LNF_DONE" -eq 1 ]] && sleep 3
    verify() {   # verify <file> <group> <key> <wanted> <label>
        local now; now="$(kreadconfig6 --file "$1" --group "$2" --key "$3" --default '__UNSET__' 2>/dev/null || true)"
        if [[ "$now" != "$4" ]]; then
            warn "$5 was changed to '$now' while reloading; setting it back to '$4'."
            kw "$1" "$2" "$3" "$4"
            [[ "$5" == 'Plasma style' ]] && have plasma-apply-desktoptheme && quiet plasma-apply-desktoptheme "$PSTYLE" || true
            [[ "$5" == 'Window decoration' ]] && reload_kwin || true
        fi
    }
    verify plasmarc Theme name "$PSTYLE" 'Plasma style'
    if [[ "$DECO_AVAILABLE" -eq 1 ]]; then verify kwinrc org.kde.kdecoration2 theme "__aurorae__qml__$DECO" 'Window decoration'; fi
    verify kdeglobals General ColorScheme "$SCHEME" 'Colour scheme'
    verify kdeglobals Icons Theme "$ICONS" 'Icon theme'
    verify kdeglobals KDE widgetStyle "$WSTYLE" 'Application style'
fi

info "Finished: Tomo $MODE ($ACC) is applied."
cat <<EOF

  Global theme : $LNF          Plasma style : $PSTYLE
  Colours      : $SCHEME      Decoration   : $([[ "$DECO_AVAILABLE" -eq 1 ]] && printf Kokoro-Aurora || printf "unchanged (decoration unavailable)")
  Icons        : $ICONS
  App style    : $WSTYLE
$([[ $KONSOLE -eq 1 ]] && printf '  Konsole      : %s\n' "$KPROFILE")
Try the other look : $HERE/installer/apply.sh $([[ $MODE == light ]] && echo dark || echo light) [--accent mint|sakura|lavender|sky|gray] [--style tomo] [--deco kokoroaurora] [--widgets breeze]
Go back            : $HERE/installer/uninstall.sh   (restores your earlier settings and removes the files)
EOF
