#!/usr/bin/env bash
# Deploy an ESO add-on to the game's AddOns folder, backing up what it replaces.
#
# Backups live OUTSIDE the ESO directories:
#   <backup-root>/<AddonName>/original/        first time the add-on is replaced
#   <backup-root>/<AddonName>/<YYYYmmdd-HHMMSS>/   every later replacement
#
# Usage:
#   deploy.sh <AddonName> <source-dir> [options]
#   deploy.sh <AddonName> --backup-only [options]   (back up, then let the caller install)
#
# Options:
#   --addons-dir DIR   ESO AddOns folder   (env ESO_ADDONS_DIR, default: found as below)
#   --backup-root DIR  backup root         (env ESO_BACKUP_ROOT, default: ~/eso-addon-backups)
#   --dry-run          print what would happen, change nothing
#
# Without --addons-dir or ESO_ADDONS_DIR, the live client's AddOns folder is looked up:
# $ESO_LIVE_DIR/AddOns, then Documents (or OneDrive/Documents) under /mnt/c/Users/* on WSL,
# ~/Documents on macOS, or the Steam (Proton) prefix on Linux. The first one that exists wins.
#
# Source of truth: tools/claude-skills/deploy-eso-addon in the ESOExporter repository;
# tools/dev-setup.sh --install copies it to ~/.claude/skills. Edit it there, not here.
set -euo pipefail

find_addons_dir() {
  local candidates=() dir suffix
  [ -n "${ESO_LIVE_DIR:-}" ] && candidates+=("$ESO_LIVE_DIR")
  if grep -qi microsoft /proc/version 2>/dev/null; then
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
  for dir in "${candidates[@]}"; do
    if [ -d "$dir/AddOns" ]; then
      echo "$dir/AddOns"
      return 0
    fi
  done
  return 1
}

ADDONS_DIR="${ESO_ADDONS_DIR:-}"
BACKUP_ROOT="${ESO_BACKUP_ROOT:-$HOME/eso-addon-backups}"
DRY=0
BACKUP_ONLY=0
NAME=""
SRC=""

die() { echo "error: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --addons-dir)  ADDONS_DIR="${2:?}"; shift 2 ;;
    --backup-root) BACKUP_ROOT="${2:?}"; shift 2 ;;
    --dry-run)     DRY=1; shift ;;
    --backup-only) BACKUP_ONLY=1; shift ;;
    -h|--help)     sed -n '2,18p' "$0"; exit 0 ;;
    -*)            die "unknown option: $1" ;;
    *)             if [ -z "$NAME" ]; then NAME="$1"; elif [ -z "$SRC" ]; then SRC="$1"; else die "unexpected argument: $1"; fi; shift ;;
  esac
done

[ -n "$NAME" ] || die "add-on name required"
case "$NAME" in */*|.|..|"") die "invalid add-on name: $NAME" ;; esac
if [ -z "$ADDONS_DIR" ]; then
  ADDONS_DIR="$(find_addons_dir)" ||
    die "AddOns folder not found; pass --addons-dir or set ESO_ADDONS_DIR (or ESO_LIVE_DIR)"
fi
[ -d "$ADDONS_DIR" ] || die "AddOns folder not found: $ADDONS_DIR"

ADDONS_DIR="$(cd "$ADDONS_DIR" && pwd -P)"
mkdir -p "$BACKUP_ROOT"
BACKUP_ROOT="$(cd "$BACKUP_ROOT" && pwd -P)"
# .../Elder Scrolls Online/live/AddOns -> .../Elder Scrolls Online (covers live, pts, etc.)
ESO_ROOT="$(dirname "$(dirname "$ADDONS_DIR")")"
case "$BACKUP_ROOT/" in
  "$ESO_ROOT"/*) die "backup root must be outside the ESO directory ($ESO_ROOT): $BACKUP_ROOT" ;;
esac

if [ "$BACKUP_ONLY" -eq 0 ]; then
  [ -n "$SRC" ] || die "source dir required (or use --backup-only)"
  [ -d "$SRC" ] || die "source dir not found: $SRC"
  SRC="$(cd "$SRC" && pwd -P)"
  [ -f "$SRC/$NAME.txt" ] || die "no manifest $NAME.txt in $SRC (is this the add-on root?)"
fi

DEST="$ADDONS_DIR/$NAME"
run() { if [ "$DRY" -eq 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

# --- backup ---
if [ -d "$DEST" ]; then
  ADDON_BACKUPS="$BACKUP_ROOT/$NAME"
  if [ ! -e "$ADDON_BACKUPS/original" ]; then
    TARGET="$ADDON_BACKUPS/original"
  else
    TARGET="$ADDON_BACKUPS/$(date +%Y%m%d-%H%M%S)"
    [ ! -e "$TARGET" ] || die "backup dir already exists: $TARGET"
  fi
  echo "Backing up $DEST -> $TARGET"
  run mkdir -p "$ADDON_BACKUPS"
  run cp -a "$DEST" "$TARGET"
  if [ "$DRY" -eq 0 ]; then
    [ -d "$TARGET" ] || die "backup failed: $TARGET missing"
    echo "  $(find "$TARGET" -type f | wc -l) files backed up"
  fi
else
  echo "No existing $DEST - fresh install, nothing to back up."
fi

[ "$BACKUP_ONLY" -eq 1 ] && { echo "Backup only; skipping deploy."; exit 0; }

# --- deploy (mirror: removes files that no longer exist in the source) ---
echo "Deploying $SRC -> $DEST"
run mkdir -p "$DEST"
if command -v rsync >/dev/null 2>&1; then
  run rsync -a --delete "$SRC/" "$DEST/"
else
  # Safe because DEST was just validated to be "$ADDONS_DIR/$NAME" with a non-empty, slash-free NAME.
  run find "$DEST" -mindepth 1 -delete
  run cp -a "$SRC/." "$DEST/"
fi
echo "Done. In game: /reloadui"
