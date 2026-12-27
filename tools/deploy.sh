#!/usr/bin/env bash
# Copy the add-ons in src/ into the game's AddOns folder.
#
# Usage: tools/deploy.sh [--dry-run]     (or: task deploy [-- --dry-run])
#
# Finds the game folder like tools/dev-setup.sh does; set ESO_LIVE_DIR if yours is elsewhere, and
# then only that folder is used. If the game folder has no AddOns folder yet (no add-on was ever
# installed), asks before creating it.
# Each add-on folder is replaced whole (so a deleted source file does not linger in the game),
# and nothing outside the add-ons listed below is touched. Then run /reloadui in game.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADDONS=(LibExportStore ESOExporterData ESOExporter)

dry=0
case "${1:-}" in
    "") ;;
    --dry-run) dry=1 ;;
    *)
        echo "usage: tools/deploy.sh [--dry-run]" >&2
        exit 2
        ;;
esac

candidates=()
if [ -n "${ESO_LIVE_DIR:-}" ]; then
    if [ ! -d "$ESO_LIVE_DIR" ]; then
        echo "deploy: ESO_LIVE_DIR is not a folder: $ESO_LIVE_DIR" >&2
        exit 1
    fi
    candidates+=("$ESO_LIVE_DIR")
elif grep -qi microsoft /proc/version 2>/dev/null; then
    for dir in /mnt/c/Users/*/Documents/"Elder Scrolls Online"/live \
        /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live; do
        candidates+=("$dir")
    done
elif [ "$(uname -s)" = Darwin ]; then
    candidates+=("$HOME/Documents/Elder Scrolls Online/live")
else
    suffix="steamapps/compatdata/306130/pfx/drive_c/users/steamuser/Documents/Elder Scrolls Online/live"
    candidates+=("$HOME/.steam/steam/$suffix" "$HOME/.local/share/Steam/$suffix"
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/$suffix")
fi

live=""
for dir in "${candidates[@]}"; do
    if [ -d "$dir/AddOns" ]; then
        live="$dir"
        break
    fi
done
# Else a game folder that has no AddOns folder yet.
if [ -z "$live" ]; then
    for dir in "${candidates[@]}"; do
        if [ -d "$dir" ]; then
            live="$dir"
            break
        fi
    done
fi
if [ -z "$live" ]; then
    echo "deploy: game folder not found; set ESO_LIVE_DIR to it (the folder named live)" >&2
    exit 1
fi

for name in "${ADDONS[@]}"; do
    if [ ! -f "$ROOT/src/$name/$name.txt" ]; then
        echo "deploy: src/$name/$name.txt is missing" >&2
        exit 1
    fi
done

if [ ! -d "$live/AddOns" ]; then
    if [ "$dry" = 1 ]; then
        echo "deploy: would ask to create $live/AddOns"
    elif [ ! -t 0 ]; then
        echo "deploy: $live has no AddOns folder; create it, or run this in a terminal to be asked" >&2
        exit 1
    else
        printf 'deploy: %s has no AddOns folder. Create it? [y/N] ' "$live"
        read -r reply || reply=""
        case "$reply" in
            y | Y | yes | Yes | YES) mkdir "$live/AddOns" ;;
            *)
                echo "deploy: nothing copied" >&2
                exit 1
                ;;
        esac
    fi
fi

echo "deploy: $ROOT/src -> $live/AddOns"
for name in "${ADDONS[@]}"; do
    if [ "$dry" = 1 ]; then
        echo "  would replace $name"
    else
        rm -rf "${live:?}/AddOns/${name:?}"
        cp -R "$ROOT/src/$name" "$live/AddOns/$name"
        echo "  replaced $name"
    fi
done
[ "$dry" = 1 ] || echo "deploy: done. Run /reloadui in game."
