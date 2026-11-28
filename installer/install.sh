#!/usr/bin/env bash
# Tomo OS - Kokoro Desktop :: install.sh
#
# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
# SPDX-License-Identifier: MIT
#
# Copies every Tomo / Kokoro component from ../themes into the KDE data directories.
# It does NOT change your current desktop settings - run ./apply.sh for that,
# and ./uninstall.sh to remove everything again.
#
#   ./install.sh                       current user   (~/.local/share)
#   sudo ./install.sh --system         whole system   (/usr/share) incl. SDDM + Plymouth
#   DESTDIR=/stage ./install.sh --system    staged tree for an OS image build
#   ./install.sh --dry-run             show what would happen, change nothing
#   sudo ./install.sh --system --plymouth light|dark   also make that boot splash the default
set -Eeuo pipefail
IFS=$'\n\t'

SYSTEM_MODE=0
DRY=0
BUILD_STYLE=1
ACTIVATE_SDDM=1
PLYMOUTH=''

usage() {
    cat <<'USAGE'
Tomo OS - Kokoro Desktop :: install.sh   (MIT License, UniCone-dev)

Usage:
  ./install.sh                        Install for the current user
  sudo ./install.sh --system          Install system-wide (also SDDM + Plymouth assets)
  DESTDIR=/stage ./install.sh --system   Install into a staged filesystem tree
  ./install.sh --dry-run              Print the plan, change nothing
  ./install.sh --no-style-build       Skip building the TomoSoft application style (Qt6, C++)
  sudo ./install.sh --system --no-sddm-activate   Install the SDDM theme but do not make it the login screen
  sudo ./install.sh --system --plymouth light|dark   Also set the Tomo boot splash and rebuild the initramfs

The TomoSoft application style (soft neumorphic Qt6 widget style + settings app) is compiled
from themes/application-style when cmake, a C++ compiler and the Qt6 development files exist
(Debian: sudo apt install build-essential cmake qt6-base-dev). Without them everything else
still installs and apply.sh keeps the Breeze application style.

Installed: Plasma styles (Tomo Light/Dark), global themes (Tomo Light/Dark),
colour schemes, the Kokoro Aurora window decoration, icon themes (Kokoro, Kokoro-Dark),
wallpapers (incl. Tomo Fuji Sakura Day/Night) and the dynamic wallpaper plugin, Kokoro
widgets, Tomo Drawer, Konsole skins and branding. With --system the Tomo Kokoro SDDM login
screen is installed AND made the default login theme. Your desktop look is not touched
by install.sh; use ./apply.sh for that.
Targets KDE Plasma 6.0+; the actual UI must still be verified on each 6.x release.
USAGE
}

die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '[Tomo] %s\n' "$*"; }
warn() { printf '[Tomo] WARNING: %s\n' "$*" >&2; }

ARGS=("$@")
for ((ai=0; ai<${#ARGS[@]}; ai++)); do
    arg="${ARGS[$ai]}"
    case "$arg" in
        --plymouth) ai=$((ai+1)); PLYMOUTH="${ARGS[$ai]:-}" ;;
        --system)  SYSTEM_MODE=1 ;;
        --dry-run) DRY=1 ;;
        --no-style-build) BUILD_STYLE=0 ;;
        --no-sddm-activate) ACTIVATE_SDDM=0 ;;
        --plymouth=*) PLYMOUTH="${arg#--plymouth=}" ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $arg (see --help)." ;;
    esac
done

SCRIPT_PATH="$(readlink -f -- "${BASH_SOURCE[0]}")"
HERE="$(cd -- "$(dirname -- "$SCRIPT_PATH")/.." && pwd -P)"
COMP="$HERE/themes"
[[ -d "$COMP/look-and-feel" && -d "$COMP/plasma-style" ]] || \
    die 'themes/ not found. Keep the installer/ and themes/ folders side by side (do not move install.sh out of installer/).'

# ------------------------------------------------------------------ scope / paths
DEST_ROOT=''
if [[ -n "${DESTDIR:-}" ]]; then
    [[ "$SYSTEM_MODE" -eq 1 ]] || die 'DESTDIR can only be used together with --system.'
    [[ "$DRY" -eq 1 ]] || mkdir -p -- "$DESTDIR"
    DEST_ROOT="$(cd -- "$DESTDIR" 2>/dev/null && pwd -P || printf '%s' "$DESTDIR")"
fi

if [[ "$SYSTEM_MODE" -eq 1 && "$EUID" -ne 0 && -z "$DEST_ROOT" && "$DRY" -eq 0 ]]; then
    command -v sudo >/dev/null 2>&1 || die 'sudo is required for --system. Run as root or install sudo.'
    info 'Asking for administrator permission for the system-wide install...'
    exec sudo -- "$SCRIPT_PATH" "$@"
fi
if [[ "$SYSTEM_MODE" -eq 0 && "$EUID" -eq 0 ]]; then
    die 'Do not run the user install with sudo. Use ./install.sh, or sudo ./install.sh --system.'
fi

if [[ "$SYSTEM_MODE" -eq 1 ]]; then
    SHARE="${DEST_ROOT}/usr/share"
    STATE="${DEST_ROOT}/var/lib/tomo-kokoro"
    SCOPE='system-wide'
else
    [[ -n "${HOME:-}" && -d "$HOME" ]] || die 'Cannot determine the home directory.'
    SHARE="${XDG_DATA_HOME:-$HOME/.local/share}"
    STATE="${XDG_STATE_HOME:-$HOME/.local/state}/tomo-kokoro"
    SCOPE='current user'
fi
MANIFEST="$STATE/manifest"

# ------------------------------------------------------------------ Plasma version (6.0 .. latest)
PLASMA_VERSION=''
if command -v plasmashell >/dev/null 2>&1; then
    PLASMA_VERSION="$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1 || true)"
fi
if [[ -n "$PLASMA_VERSION" ]]; then
    PLASMA_MAJOR="${PLASMA_VERSION%%.*}"
    if (( PLASMA_MAJOR < 6 )); then
        die "Detected Plasma $PLASMA_VERSION. Tomo OS / Kokoro needs Plasma 6.0 or newer (Plasma 5 is not supported)."
    elif (( PLASMA_MAJOR == 6 )); then
        info "Detected KDE Plasma $PLASMA_VERSION - supported (6.0 and every newer 6.x)."
    else
        warn "Plasma $PLASMA_VERSION is newer than the 6.x series these assets were written for; continuing."
    fi
else
    warn 'plasmashell not found - staging the files only (fine for image building).'
fi

if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    ID_LIKE_VALUE="$(. /etc/os-release; printf '%s %s' "${ID:-}" "${ID_LIKE:-}")"
    case " $ID_LIKE_VALUE " in
        *' debian '*) : ;;
        *) warn 'Designed for Debian-based Tomo OS; other distributions work too because only KDE/Freedesktop paths are used.' ;;
    esac
fi

# ------------------------------------------------------------------ file helpers (backup + manifest)
if [[ "$DRY" -eq 0 ]]; then
    mkdir -p -- "$SHARE" "$STATE/backup"
    touch "$MANIFEST"
fi

is_tracked() { [[ -f "$MANIFEST" ]] && grep -Fqx -- "$1" "$MANIFEST"; }

backup_existing() {
    local target="$1" backup_path="$STATE/backup$1"
    if [[ -e "$target" || -L "$target" ]]; then
        if ! is_tracked "$target" && [[ ! -e "$backup_path" && ! -L "$backup_path" ]]; then
            mkdir -p -- "$(dirname -- "$backup_path")"
            cp -a -- "$target" "$backup_path"
            info "Kept your existing copy: $target"
        fi
    fi
}

track_target() { is_tracked "$1" || printf '%s\n' "$1" >> "$MANIFEST"; }

prepare_target() {
    backup_existing "$1"
    track_target "$1"
    rm -rf -- "$1"
    mkdir -p -- "$(dirname -- "$1")"
}

COUNT=0
install_dir() {      # install_dir <source dir> <target dir>
    local src="$1" dst="$2"
    [[ -d "$src" ]] || die "Missing asset directory: $src"
    COUNT=$((COUNT + 1))
    if [[ "$DRY" -eq 1 ]]; then printf '  dir  %s -> %s\n' "${src#"$HERE"/}" "$dst"; return; fi
    prepare_target "$dst"
    cp -a -- "$src" "$dst"
}
install_file() {     # install_file <source file> <target file>
    local src="$1" dst="$2"
    [[ -f "$src" ]] || die "Missing asset file: $src"
    COUNT=$((COUNT + 1))
    if [[ "$DRY" -eq 1 ]]; then printf '  file %s -> %s\n' "${src#"$HERE"/}" "$dst"; return; fi
    prepare_target "$dst"
    cp -a -- "$src" "$dst"
    chmod u+rw,go+r -- "$dst"
}

remove_obsolete_target() {  # remove an old Tomo/Kokoro component while preserving uninstall restoration
    local target="$1"
    [[ -e "$target" || -L "$target" ]] || return 0
    COUNT=$((COUNT + 1))
    if [[ "$DRY" -eq 1 ]]; then printf '  rm   obsolete %s\n' "$target"; return 0; fi
    backup_existing "$target"
    track_target "$target"
    rm -rf -- "$target"
    info "Removed superseded component: $target"
}


# ------------------------------------------------------------------ TomoSoft application style (Qt6 plugin)
STYLE_STATUS='not built'
SDDM_STATUS='installed, not activated'
build_app_style() {
    local src="$COMP/application-style" log build plugin_root bin_dir qtp tmp
    [[ -f "$src/CMakeLists.txt" ]] || { STYLE_STATUS='sources missing'; return 0; }
    if [[ "$DRY" -eq 1 ]]; then
        printf '  build %s -> tomosoft.so + tomosoft-settings\n' "themes/application-style"
        STYLE_STATUS='dry run'
        return 0
    fi
    if ! command -v cmake >/dev/null 2>&1 || ! command -v c++ >/dev/null 2>&1; then
        warn 'TomoSoft style not built: cmake and a C++ compiler are needed.'
        warn '  sudo apt install build-essential cmake qt6-base-dev     then run ./install.sh again'
        return 0
    fi
    build="$(mktemp -d "${TMPDIR:-/tmp}/tomosoft-build.XXXXXX")"
    log="$STATE/style-build.log"
    mkdir -p -- "$STATE"
    info 'Building the TomoSoft application style (Qt6)...'
    if ! { cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release \
            && cmake --build "$build" -j "$(nproc 2>/dev/null || echo 2)"; } >"$log" 2>&1 \
       || [[ ! -f "$build/tomosoft.so" ]]; then
        warn "TomoSoft style build failed - the rest is installed. Log: $log"
        tail -n 15 -- "$log" >&2 || true
        warn 'Most often the Qt6 development files are missing: sudo apt install qt6-base-dev'
        rm -rf -- "$build"
        STYLE_STATUS='build failed'
        return 0
    fi

    if [[ "$SYSTEM_MODE" -eq 1 ]]; then
        qtp=''
        if   command -v qtpaths6 >/dev/null 2>&1; then qtp="$(qtpaths6 --plugin-dir 2>/dev/null || true)"
        elif command -v qmake6   >/dev/null 2>&1; then qtp="$(qmake6 -query QT_INSTALL_PLUGINS 2>/dev/null || true)"
        fi
        if [[ -z "$qtp" || ! -d "$qtp" ]]; then
            qtp="/usr/lib/$(c++ -dumpmachine 2>/dev/null || echo x86_64-linux-gnu)/qt6/plugins"
            [[ -d "$qtp" ]] || qtp=/usr/lib/qt6/plugins
        fi
        plugin_root="${DEST_ROOT}${qtp}"
        bin_dir="${DEST_ROOT}/usr/bin"
    else
        plugin_root="$(dirname -- "$SHARE")/lib/qt6/plugins"
        bin_dir="$(dirname -- "$SHARE")/bin"
    fi

    install_file "$build/tomosoft.so" "$plugin_root/styles/tomosoft.so"
    chmod 755 -- "$plugin_root/styles/tomosoft.so" 2>/dev/null || true
    install_file "$build/tomosoft-settings" "$bin_dir/tomosoft-settings"
    chmod 755 -- "$bin_dir/tomosoft-settings" 2>/dev/null || true

    tmp="$(mktemp "${TMPDIR:-/tmp}/tomosoft-desktop.XXXXXX")"
    sed "s|^Exec=.*|Exec=$bin_dir/tomosoft-settings|" "$src/tomosoft-settings.desktop" > "$tmp"
    install_file "$tmp" "$SHARE/applications/tomosoft-settings.desktop"
    rm -f -- "$tmp"

    if [[ "$SYSTEM_MODE" -eq 0 ]]; then
        # Qt only looks in its own plugin folders; tell the Plasma session about ~/.local/lib/qt6/plugins.
        tmp="$(mktemp "${TMPDIR:-/tmp}/tomosoft-env.XXXXXX")"
        printf '# Tomo OS - lets Qt find the TomoSoft application style installed for this user\nexport QT_PLUGIN_PATH="%s${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"\n' "$plugin_root" > "$tmp"
        install_file "$tmp" "${XDG_CONFIG_HOME:-$HOME/.config}/plasma-workspace/env/tomosoft-style.sh"
        rm -f -- "$tmp"
    fi
    rm -rf -- "$build"
    STYLE_STATUS='installed'
    info 'TomoSoft application style installed.'
}

# ------------------------------------------------------------------ install
info "Installing Tomo OS / Kokoro Desktop ($SCOPE)..."
shopt -s nullglob

# Remove obsolete active packages from earlier releases. They are recorded in the manifest
# and backed up first, so uninstall.sh can restore pre-install user files safely.
for old in \
  "$SHARE/plasma/desktoptheme/Kokoro" \
  "$SHARE/plasma/desktoptheme/Kokoro-Dark" \
  "$SHARE/plasma/look-and-feel/org.kokoro.light" \
  "$SHARE/plasma/look-and-feel/org.kokoro.dark"; do
    remove_obsolete_target "$old"
done
for old in "$SHARE"/kwin/decorations/TomoOS*; do [[ -e "$old" ]] && remove_obsolete_target "$old"; done
for old in "$SHARE"/aurorae/themes/Kokoro*; do [[ -e "$old" ]] && remove_obsolete_target "$old"; done

# Validate the replacement Aurora 2.2 package before attempting to install it.
AURORA_PACKAGE="$COMP/window-decorations/kwin4_decoration_qml_kokoroaurora"
if [[ -f "$AURORA_PACKAGE/metadata.json" && -f "$AURORA_PACKAGE/contents/ui/main.qml" && -f "$AURORA_PACKAGE/contents/ui/config.ui" ]]; then
    info 'Kokoro Aurora package is complete and will be installed with the other KWin decorations.'
else
    warn 'Kokoro Aurora package is incomplete; expected metadata.json, contents/ui/main.qml and contents/ui/config.ui.'
fi

for f in "$COMP"/color-schemes/*.colors;        do install_file "$f" "$SHARE/color-schemes/$(basename -- "$f")"; done
for d in "$COMP"/icons/*/;                      do install_dir  "${d%/}" "$SHARE/icons/$(basename -- "$d")"; done
for d in "$COMP"/plasma-style/*/;               do install_dir  "${d%/}" "$SHARE/plasma/desktoptheme/$(basename -- "$d")"; done
for d in "$COMP"/look-and-feel/*/;              do install_dir  "${d%/}" "$SHARE/plasma/look-and-feel/$(basename -- "$d")"; done
for d in "$COMP"/wallpaper-plugin/*/;           do install_dir  "${d%/}" "$SHARE/plasma/wallpapers/$(basename -- "$d")"; done
for d in "$COMP"/wallpapers/*/;                 do install_dir  "${d%/}" "$SHARE/wallpapers/$(basename -- "$d")"; done
for d in "$COMP"/window-decorations/*/;         do install_dir  "${d%/}" "$SHARE/kwin/decorations/$(basename -- "$d")"; done
for f in "$COMP"/konsole/*;                     do [[ -f "$f" ]] && install_file "$f" "$SHARE/konsole/$(basename -- "$f")"; done
for d in "$COMP"/widgets/*/ "$COMP"/drawer/*/;  do install_dir  "${d%/}" "$SHARE/plasma/plasmoids/$(basename -- "$d")"; done

install_dir  "$COMP/branding/tomo"   "$SHARE/tomo/branding"
install_dir  "$COMP/branding/kokoro" "$SHARE/kokoro/branding"
install_file "$COMP/branding/os-release.tomo.example" "$SHARE/tomo/os-release.example"

if [[ "$SYSTEM_MODE" -eq 1 ]]; then
    install_dir "$COMP/sddm/tomo-kokoro"  "$SHARE/sddm/themes/tomo-kokoro"
    install_dir "$COMP/plymouth/tomo"      "$SHARE/plymouth/themes/tomo"
    install_dir "$COMP/plymouth/tomo-dark" "$SHARE/plymouth/themes/tomo-dark"
    if [[ "$ACTIVATE_SDDM" -eq 1 ]]; then
        # 99- sorts after kde_settings.conf, so the Tomo Kokoro login screen wins.
        tmp="$(mktemp "${TMPDIR:-/tmp}/tomo-sddm.XXXXXX")"
        printf '# Tomo OS - login screen (written by Tomo-OS-Kokoro install.sh)\n[Theme]\nCurrent=tomo-kokoro\n' > "$tmp"
        install_file "$tmp" "${DEST_ROOT}/etc/sddm.conf.d/99-tomo-kokoro.conf"
        rm -f -- "$tmp"
        SDDM_STATUS='activated (tomo-kokoro)'
    fi
fi
shopt -u nullglob

if [[ "$BUILD_STYLE" -eq 1 ]]; then build_app_style; fi

# Optional: make a Tomo boot splash the default (needs a real system install; rebuilds the initramfs).
PLYMOUTH_STATUS='installed, not activated'
if [[ -n "$PLYMOUTH" ]]; then
    [[ "$SYSTEM_MODE" -eq 1 ]] || die '--plymouth needs --system.'
    case "$PLYMOUTH" in light) PLY=tomo ;; dark) PLY=tomo-dark ;; *) die '--plymouth needs light or dark.' ;; esac
    if [[ "$DRY" -eq 1 ]]; then printf '  + plymouth-set-default-theme -R %s\n' "$PLY"; PLYMOUTH_STATUS="would activate $PLY"
    elif [[ -n "$DEST_ROOT" ]]; then warn 'DESTDIR install: run  plymouth-set-default-theme -R '"$PLY"'  inside the target system.'
    elif command -v plymouth-set-default-theme >/dev/null 2>&1; then
        if plymouth-set-default-theme -R "$PLY" >/dev/null 2>&1; then PLYMOUTH_STATUS="activated ($PLY)"; else warn "plymouth-set-default-theme failed - run it manually: sudo plymouth-set-default-theme -R $PLY"; fi
    else warn 'plymouth-set-default-theme not found; install the plymouth package, then: sudo plymouth-set-default-theme -R '"$PLY"; fi
fi

if [[ "$DRY" -eq 1 ]]; then
    info "Dry run finished: $COUNT items would be installed. Nothing was changed."
    exit 0
fi

# ------------------------------------------------------------------ caches
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    for t in Kokoro Kokoro-Dark; do
        gtk-update-icon-cache -f -t "$SHARE/icons/$t" >/dev/null 2>&1 || true
    done
fi
if [[ "$SYSTEM_MODE" -eq 0 ]]; then
    # Drop cached copies of the Tomo styles so an updated theme shows up immediately.
    CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
    rm -f -- "$CACHE"/plasma-svgelements-Tomo* "$CACHE"/plasma_theme_Tomo* 2>/dev/null || true
    if   command -v kbuildsycoca6 >/dev/null 2>&1; then kbuildsycoca6 >/dev/null 2>&1 || true
    fi
fi
printf '%s\n' "installed $(date -u +%Y-%m-%dT%H:%M:%SZ) plasma=${PLASMA_VERSION:-unknown}" > "$STATE/install-receipt"

info "Done - $COUNT items installed ($SCOPE)."
cat <<EOF

Installed
  - Plasma styles: Tomo Light / Dark  - Global themes: Tomo Light / Tomo Dark
  - $(ls "$COMP"/color-schemes/*.colors | wc -l) colour schemes, Kokoro Aurora v2.3 window decoration, Kokoro / Kokoro-Dark icons
  - Wallpapers (Tomo Fuji Sakura Day/Night + Kokoro packs, up to 8K) + Kokoro Dynamic wallpaper plugin
  - Widgets: Clock, Weather, Photo Frame, Notes     - Tomo Drawer app launcher
  - Konsole skins: $(ls "$COMP"/konsole/*.profile | wc -l) profiles with matching colour schemes
EOF
printf '  - TomoSoft application style (soft neumorphic Qt6 widget style + settings app): %s\n' "$STYLE_STATUS"
if [[ "$STYLE_STATUS" == installed && "$SYSTEM_MODE" -eq 0 ]]; then
    printf '    Log out and in once so every app can find it. Settings: tomosoft-settings\n'
fi
if [[ "$SYSTEM_MODE" -eq 1 ]]; then
    printf '  - SDDM login theme "tomo-kokoro": %s\n  - Plymouth boot splash "tomo" / "tomo-dark": %s\n' "$SDDM_STATUS" "$PLYMOUTH_STATUS"
    [[ "$PLYMOUTH_STATUS" == 'installed, not activated' ]] && printf '    (activate with: sudo plymouth-set-default-theme -R tomo   or   tomo-dark)\n'
fi
cat <<EOF

Next:   $HERE/installer/apply.sh light      (or: dark)
Remove: $HERE/installer/uninstall.sh$([[ "$SYSTEM_MODE" -eq 1 ]] && printf ' --system' || true)
EOF
