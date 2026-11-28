#!/usr/bin/env bash
# Tomo OS - Kokoro Desktop :: uninstall.sh
#
# Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>
# SPDX-License-Identifier: MIT
#
# 1. Puts back the desktop settings that installer/apply.sh recorded (colours, icons, Plasma
#    style, decoration, splash, cursor, Konsole profile, panels and desktop widgets).
# 2. Removes every file installer/install.sh installed and restores same-named files that
#    existed before.
#
#   ./uninstall.sh                     current user
#   sudo ./uninstall.sh --system       system-wide files (user settings stay per user)
#   DESTDIR=/stage ./uninstall.sh --system
#   ./uninstall.sh --keep-settings     remove files only, leave current settings alone
#   ./uninstall.sh --dry-run
set -Eeuo pipefail
IFS=$'\n\t'

SYSTEM_MODE=0
KEEP_SETTINGS=0
RESTART=1
DRY=0

usage() {
    cat <<'USAGE'
Tomo OS - Kokoro Desktop :: uninstall.sh   (MIT License, UniCone-dev)

Usage:
  ./uninstall.sh                    Restore your previous look, then remove the user install
  sudo ./uninstall.sh --system      Remove the system-wide install
  DESTDIR=/stage ./uninstall.sh --system
  Options:
    --keep-settings   Do not restore desktop settings, only remove files
    --no-restart      Do not restart plasmashell / KWin
    --dry-run         Print the plan, change nothing
    -h, --help        This help

Only paths recorded by install.sh are removed; anything that was in the way during
installation is put back from the backup. /etc/os-release, GRUB, SDDM and Plymouth
configuration are never modified by Kokoro, so they are not touched here either.
USAGE
}

die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '[Tomo] %s\n' "$*"; }
warn() { printf '[Tomo] WARNING: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

for arg in "$@"; do
    case "$arg" in
        --system)        SYSTEM_MODE=1 ;;
        --keep-settings) KEEP_SETTINGS=1 ;;
        --no-restart)    RESTART=0 ;;
        --dry-run)       DRY=1 ;;
        -h|--help)       usage; exit 0 ;;
        *) die "Unknown option: $arg (see --help)." ;;
    esac
done

SCRIPT_PATH="$(readlink -f -- "${BASH_SOURCE[0]}")"
HERE="$(cd -- "$(dirname -- "$SCRIPT_PATH")/.." && pwd -P)"

DEST_ROOT=''
if [[ -n "${DESTDIR:-}" ]]; then
    [[ "$SYSTEM_MODE" -eq 1 ]] || die 'DESTDIR can only be used together with --system.'
    [[ -d "$DESTDIR" ]] || die "DESTDIR does not exist: $DESTDIR"
    DEST_ROOT="$(cd -- "$DESTDIR" && pwd -P)"
fi
if [[ "$SYSTEM_MODE" -eq 1 && "$EUID" -ne 0 && -z "$DEST_ROOT" && "$DRY" -eq 0 ]]; then
    have sudo || die 'sudo is required for --system. Run as root or install sudo.'
    info 'Asking for administrator permission for the system-wide uninstall...'
    exec sudo -- "$SCRIPT_PATH" --system
fi
if [[ "$SYSTEM_MODE" -eq 0 && "$EUID" -eq 0 ]]; then
    die 'Do not run the user uninstall with sudo. Use ./uninstall.sh, or sudo ./uninstall.sh --system.'
fi

if [[ "$SYSTEM_MODE" -eq 1 ]]; then
    SHARE="${DEST_ROOT}/usr/share"
    STATE="${DEST_ROOT}/var/lib/tomo-kokoro"
else
    [[ -n "${HOME:-}" && -d "$HOME" ]] || die 'Cannot determine the home directory.'
    SHARE="${XDG_DATA_HOME:-$HOME/.local/share}"
    STATE="${XDG_STATE_HOME:-$HOME/.local/state}/tomo-kokoro"
fi
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
APPLIED="${XDG_STATE_HOME:-$HOME/.local/state}/tomo-kokoro/applied"
MANIFEST="$STATE/manifest"

run() {
    if [[ "$DRY" -eq 1 ]]; then printf '  + %s\n' "$*"; return 0; fi
    "$@"
}
quiet() {
    if [[ "$DRY" -eq 1 ]]; then printf '  + %s\n' "$*"; return 0; fi
    "$@" >/dev/null 2>&1
}

# ------------------------------------------------------------------ 1) restore the desktop settings
restore_settings() {
    local rec="$APPLIED/previous-settings" f g k v n=0
    if [[ ! -f "$rec" ]]; then
        info 'No recorded desktop settings found (apply.sh was never run); settings are left as they are.'
        return 0
    fi
    have kwriteconfig6 || { warn 'kwriteconfig6 not found; cannot restore settings.'; return 0; }
    info 'Restoring your previous desktop settings...'
    while IFS='|' read -r f g k v; do
        [[ -n "$f" && -n "$g" && -n "$k" ]] || continue
        if [[ "$v" == '__UNSET__' ]]; then
            quiet kwriteconfig6 --file "$f" --group "$g" --key "$k" --delete || true
        else
            quiet kwriteconfig6 --file "$f" --group "$g" --key "$k" "$v" || true
        fi
        n=$((n + 1))
    done < "$rec"
    info "$n settings restored."

    # live reload where the official tools exist
    local scheme icons psty
    scheme="$(grep -F 'kdeglobals|General|ColorScheme|' "$rec" | head -n 1 | cut -d'|' -f4 || true)"
    psty="$(grep -F 'plasmarc|Theme|name|' "$rec" | head -n 1 | cut -d'|' -f4 || true)"
    if [[ -n "$scheme" && "$scheme" != '__UNSET__' ]] && have plasma-apply-colorscheme; then
        quiet plasma-apply-colorscheme "$scheme" || true
    fi
    if [[ -n "$psty" && "$psty" != '__UNSET__' ]] && have plasma-apply-desktoptheme; then
        quiet plasma-apply-desktoptheme "$psty" || true
    fi
    if have qdbus6;      then quiet qdbus6 org.kde.KWin /KWin reconfigure || true
    elif have qdbus-qt6; then quiet qdbus-qt6 org.kde.KWin /KWin reconfigure || true
    elif have dbus-send && [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
        quiet dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure || true
    fi
}

restore_layout() {
    local dir="$APPLIED/layout-backup" rc="$CONFIG/plasma-org.kde.plasma.desktop-appletsrc" st
    [[ -f "$dir/state" ]] || return 0
    [[ -f "$APPLIED/layout-applied" ]] || { info 'The Kokoro layout was never applied; your panels were not changed.'; return 0; }
    st="$(cat -- "$dir/state")"
    info 'Restoring your previous panels and desktop widgets...'
    local running=0
    pgrep -x plasmashell >/dev/null 2>&1 && running=1
    if [[ "$running" -eq 1 && "$RESTART" -eq 1 ]]; then
        if have kquitapp6; then quiet kquitapp6 plasmashell || true; sleep 1; fi
    fi
    if [[ "$st" == present && -f "$dir/plasma-org.kde.plasma.desktop-appletsrc" ]]; then
        run cp -f -- "$dir/plasma-org.kde.plasma.desktop-appletsrc" "$rc"
    elif [[ "$st" == absent ]]; then
        run rm -f -- "$rc"      # there was no custom layout before: Plasma rebuilds its default one
    fi
    if [[ "$running" -eq 1 && "$RESTART" -eq 1 && "$DRY" -eq 0 ]]; then
        if have systemctl && systemctl --user cat plasma-plasmashell.service >/dev/null 2>&1; then
            systemctl --user restart plasma-plasmashell.service || true
        elif have kstart; then
            (kstart plasmashell >/dev/null 2>&1 &) || true
        else
            warn 'Please log out and in again so Plasma reloads your panels.'
        fi
    elif [[ "$running" -eq 1 ]]; then
        warn 'plasmashell was not restarted; log out and in again to see your old panels.'
    fi
}

if [[ "$SYSTEM_MODE" -eq 0 && "$KEEP_SETTINGS" -eq 0 ]]; then
    restore_settings
    restore_layout
elif [[ "$SYSTEM_MODE" -eq 1 ]]; then
    info 'System mode removes files only. Each user who ran apply.sh should run ./uninstall.sh once as themselves first.'
fi

# ------------------------------------------------------------------ 2) remove installed files
if [[ ! -f "$MANIFEST" ]]; then
    info 'No Kokoro install manifest found; no files were removed.'
else
    info 'Removing installed Kokoro files and restoring anything that was replaced...'
    REMOVED=0; RESTORED=0
    # Read the manifest in reverse so child paths go before parents.
    mapfile -t ENTRIES < <(tac -- "$MANIFEST")
    for target in "${ENTRIES[@]}"; do
        [[ -n "$target" ]] || continue
        # The manifest is local state, but still never delete outside the places install.sh writes to.
        if [[ "$SYSTEM_MODE" -eq 1 ]]; then
            case "$target" in
                "${DEST_ROOT}/usr"/*) ;;
                *) warn "Skipping unexpected manifest path: $target"; continue ;;
            esac
        else
            LOCAL_ROOT="$(dirname -- "$SHARE")"
            case "$target" in
                "$SHARE"/*|"$LOCAL_ROOT"/lib/qt6/plugins/styles/*|"$LOCAL_ROOT"/bin/tomosoft-settings|"$CONFIG"/plasma-workspace/env/tomosoft-style.sh) ;;
                *) warn "Skipping unexpected manifest path: $target"; continue ;;
            esac
        fi
        case "$target" in *'/../'*|*'/..') warn "Skipping suspicious manifest path: $target"; continue ;; esac
        run rm -rf -- "$target"
        REMOVED=$((REMOVED + 1))
        backup="$STATE/backup$target"
        if [[ -e "$backup" || -L "$backup" ]]; then
            run mkdir -p -- "$(dirname -- "$target")"
            run cp -a -- "$backup" "$target"
            RESTORED=$((RESTORED + 1))
        fi
    done
    info "$REMOVED items removed, $RESTORED earlier items restored."
fi

# ------------------------------------------------------------------ 3) tidy up state + caches
if [[ "$DRY" -eq 0 ]]; then
    rm -f -- "$STATE/manifest" "$STATE/install-receipt"
    rm -rf -- "$STATE/backup"
    if [[ "$SYSTEM_MODE" -eq 0 && "$KEEP_SETTINGS" -eq 0 ]]; then
        rm -rf -- "$APPLIED"
    fi
    rmdir -- "$STATE" 2>/dev/null || true
    if [[ "$SYSTEM_MODE" -eq 0 ]]; then
        CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
        rm -f -- "$CACHE"/plasma-svgelements-Tomo* "$CACHE"/plasma_theme_Tomo* 2>/dev/null || true
        have kbuildsycoca6 && kbuildsycoca6 >/dev/null 2>&1 || true
    fi
    if have gtk-update-icon-cache && [[ -d "$SHARE/icons" ]]; then
        for t in Kokoro Kokoro-Dark; do [[ -d "$SHARE/icons/$t" ]] && gtk-update-icon-cache -f -t "$SHARE/icons/$t" >/dev/null 2>&1 || true; done
    fi
fi

info 'Uninstall finished.'
if [[ "$DRY" -eq 1 ]]; then info 'Dry run: nothing was changed.'; fi
[[ "$SYSTEM_MODE" -eq 1 ]] || printf '\nIf the desktop still shows old theme names, log out and back in once.\n'
