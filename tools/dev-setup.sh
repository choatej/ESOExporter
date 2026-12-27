#!/usr/bin/env bash
# Check (and optionally set up) a development environment for ESOExporter.
# See docs/DEVELOPMENT.md for the full guide.
#
#   tools/dev-setup.sh                 check only; exits 1 if a required tool is missing
#   tools/dev-setup.sh --install       also install the user-local tools (no sudo) and sync Python
#   tools/dev-setup.sh --install --bin-dir DIR    install into DIR instead of ~/.local/bin
#
# --install downloads pinned releases of StyLua, Task and uv into the bin directory and verifies
# their SHA-256 checksums, sets this checkout's commit email to the GitHub noreply address, and
# runs `uv sync` for the uv workspace. It never uses sudo: system packages (LuaJIT, Lua 5.1, Luacheck)
# are printed as a command for you to run. Linux (including WSL) and macOS are supported.
#
# --install also asks (y/N) whether to install lychee, which only `task markdown:check` needs, into
# the bin directory. It is optional, like the skill below: without it the check still passes.
#
# --install also asks (y/N) whether to install or update the personal Claude Code skill
# deploy-eso-addon in ~/.claude/skills from tools/claude-skills/. Answering no, or running without
# a terminal, skips it with a note; it never makes the script fail.
#
# On a terminal, a check-only run that finds something --install can fix offers to run it (y/N).
# Only check-only runs offer, so a failing --install stops and asks you to rerun it by hand.

set -euo pipefail

# Pinned versions. StyLua must match the version CI uses (.github/workflows/ci.yml), because
# formatting differs between StyLua releases. lychee matches the one CI's lychee-action runs.
STYLUA_VERSION="0.20.0"
TASK_VERSION="3.54.0"
UV_VERSION="0.13.7"
LYCHEE_VERSION="0.24.2"
NOREPLY_EMAIL="401076+choatej@users.noreply.github.com"

# StyLua publishes no checksums; these were computed from the v0.20.0 release assets.
stylua_sha256() {
    case "$1" in
        linux-x86_64) echo "28eddb9257bf85b20b1c337e536b7a3d16ba308863f067d447c1f4d24c6dec64" ;;
        linux-aarch64) echo "376b675766bc0b9261b2b82c8d0f624c7e5f78e83bd8490330e0bf3d8f770ad7" ;;
        macos-x86_64) echo "858a3f6b69aaf4a1f94809f0371edb4b27fa8d1db230b55780c4b51194bc7125" ;;
        macos-aarch64) echo "f1b1cf758fd4346248c78640c9b62610b811b87190942ea828a8228dd8292ee6" ;;
        *) return 1 ;;
    esac
}

# The digests GitHub lists for the lychee-v0.24.2 release assets.
lychee_sha256() {
    case "$1" in
        x86_64-unknown-linux-gnu) echo "1f4e0ef7f6554a6ed33dd7ac144fb2e1bbed98598e7af973042fc5cd43951c9a" ;;
        aarch64-unknown-linux-gnu) echo "91a7bd65685da41b90ccb9bc867a3d649a7818042dae04ff405e55a25bddee4c" ;;
        x86_64-apple-darwin) echo "887503a9cff667d322b8d0892b40bf49976eb9507af8483220a3706cdad55978" ;;
        aarch64-apple-darwin) echo "c9d3740ea2d891854d37116c9fba840f37b6e7c89d330e7db84ac333631c4977" ;;
        *) return 1 ;;
    esac
}

INSTALL=0
BIN_DIR="${HOME}/.local/bin"
while [ $# -gt 0 ]; do
    case "$1" in
        --install) INSTALL=1 ;;
        --bin-dir)
            BIN_DIR="${2:?--bin-dir needs a directory}"
            shift
            ;;
        -h | --help)
            sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $1 (try --help)" >&2
            exit 2
            ;;
    esac
    shift
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="${BIN_DIR}:${PATH}"

# Personal Claude Code skills kept in this repository so they move between machines. They are
# installed globally (not as project skills) because they are used in other repositories too.
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SKILLS=(deploy-eso-addon)

# ---------------------------------------------------------------- platform

OS="$(uname -s)"
ARCH="$(uname -m)"
WSL=0
if [ "$OS" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null; then
    WSL=1
fi
case "$ARCH" in
    x86_64 | amd64) ARCH=x86_64 ;;
    aarch64 | arm64) ARCH=aarch64 ;;
    *)
        echo "unsupported CPU architecture: $ARCH" >&2
        exit 2
        ;;
esac
case "$OS" in
    Linux) ;;
    Darwin) ;;
    *)
        echo "unsupported system: $OS (on Windows, use WSL 2; see docs/DEVELOPMENT.md)" >&2
        exit 2
        ;;
esac

# ---------------------------------------------------------------- output

MISSING=0
LOCAL_MISSING=0  # StyLua, Task or uv, which --install provides
SYSTEM_MISSING=0 # LuaJIT, Lua 5.1 or Luacheck, from the system package manager
FIXABLE=0        # something --install can fix: the tools above, the commit email, a skill
# Colors only on a terminal, and never when NO_COLOR is set (https://no-color.org).
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != dumb ]; then
    C_OK=$'\033[32m' C_MISS=$'\033[1;31m' C_NOTE=$'\033[33m' C_BOLD=$'\033[1m' C_OFF=$'\033[0m'
else
    C_OK="" C_MISS="" C_NOTE="" C_BOLD="" C_OFF=""
fi
# Missing items and notes are also collected (one per line) for the summary at the end.
MISSING_LIST=""
NOTE_LIST=""
ok() { printf '  %sok%s      %s\n' "$C_OK" "$C_OFF" "$*"; }
missing() {
    printf '  %sMISSING%s %s\n' "$C_MISS" "$C_OFF" "$*"
    MISSING=$((MISSING + 1))
    MISSING_LIST="${MISSING_LIST}$*
"
}
note() {
    printf '  %snote%s    %s\n' "$C_NOTE" "$C_OFF" "$*"
    NOTE_LIST="${NOTE_LIST}$*
"
}
section() { printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_OFF"; }
list_items() { # color, label, newline-separated items
    local item
    printf '%s' "$3" | while IFS= read -r item; do
        printf '  %s%s%s %s\n' "$1" "$2" "$C_OFF" "$item"
    done
}

have() { command -v "$1" >/dev/null 2>&1; }

sha256_of() {
    if have sha256sum; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

# ---------------------------------------------------------------- installers

skill_state() { # name -> installed | differs | absent
    local dest="$CLAUDE_DIR/skills/$1"
    if [ ! -d "$dest" ]; then
        echo absent
    elif diff -rq "$ROOT/tools/claude-skills/$1" "$dest" >/dev/null 2>&1; then
        echo installed
    else
        echo differs
    fi
}

ask() { # question -> 0 for yes; no terminal counts as no
    local reply
    [ -t 0 ] || return 1
    printf '  %s [y/N] ' "$1"
    read -r reply || return 1
    case "$reply" in
        y | Y | yes | Yes | YES) return 0 ;;
        *) return 1 ;;
    esac
}

# What --install did with each skill, for the report: lines of "name<TAB>outcome". A string, not an
# associative array, because macOS ships bash 3.2.
SKILL_OUTCOMES=""
set_outcome() { SKILL_OUTCOMES="${SKILL_OUTCOMES}$1	$2
"; }
get_outcome() { printf '%s' "$SKILL_OUTCOMES" | awk -F '\t' -v n="$1" '$1 == n { print $2 }'; }

install_skill() { # name; an existing copy is moved aside first, never deleted
    local name="$1" dest="$CLAUDE_DIR/skills/$1" backup
    if [ -d "$dest" ]; then
        backup="$CLAUDE_DIR/skill-backups/$name-$(date +%Y%m%d-%H%M%S)"
        mkdir -p "$CLAUDE_DIR/skill-backups" || return 1
        mv "$dest" "$backup" || return 1
        echo "  moved the previous $name skill to $backup"
    fi
    mkdir -p "$CLAUDE_DIR/skills" || return 1
    cp -R "$ROOT/tools/claude-skills/$name" "$dest" || return 1
}

offer_skills() {
    local name state question
    for name in "${SKILLS[@]}"; do
        state="$(skill_state "$name")"
        case "$state" in
            installed) continue ;;
            absent) question="Install the Claude Code skill $name into $CLAUDE_DIR/skills (all projects)?" ;;
            differs) question="Your $name skill in $CLAUDE_DIR/skills differs from this repository's copy. Replace it (the old one is kept in skill-backups)?" ;;
        esac
        if [ ! -t 0 ]; then
            set_outcome "$name" "skipped: no terminal to ask (rerun --install in a terminal)"
        elif ask "$question"; then
            if install_skill "$name"; then
                echo "  installed the $name skill"
                set_outcome "$name" "installed by this run"
            else
                set_outcome "$name" "install failed; copy tools/claude-skills/$name to $CLAUDE_DIR/skills by hand"
            fi
        else
            set_outcome "$name" "declined; left as it was"
        fi
    done
}

WORK=""
# An if, not `[ ] && rm`: the trap's last status becomes the exit status, so a false test
# here would make a successful run exit 1.
INSTALL_STEP=0 # 1 while --install runs; an exit then means it stopped part way
cleanup() {
    local status=$?
    if [ -n "$WORK" ]; then
        rm -rf "$WORK"
    fi
    if [ "$INSTALL_STEP" = 1 ] && [ "$status" != 0 ]; then
        echo "--install stopped (see the error above). Fix the cause, then run tools/dev-setup.sh --install again." >&2
    fi
    exit "$status"
}
trap cleanup EXIT

download() { # url, destination, expected sha256
    curl -sSfL -o "$2" "$1"
    local actual
    actual="$(sha256_of "$2")"
    if [ "$actual" != "$3" ]; then
        echo "checksum mismatch for $1: expected $3, got $actual" >&2
        exit 1
    fi
}

install_stylua() {
    local platform
    platform="$([ "$OS" = Darwin ] && echo macos || echo linux)-${ARCH}"
    local url="https://github.com/JohnnyMorganz/StyLua/releases/download/v${STYLUA_VERSION}/stylua-${platform}.zip"
    download "$url" "$WORK/stylua.zip" "$(stylua_sha256 "$platform")"
    python3 -I -m zipfile -e "$WORK/stylua.zip" "$WORK/stylua"
    install -m 0755 "$WORK/stylua/stylua" "$BIN_DIR/stylua"
}

install_task() {
    local platform
    platform="$([ "$OS" = Darwin ] && echo darwin || echo linux)_$([ "$ARCH" = x86_64 ] && echo amd64 || echo arm64)"
    local base="https://github.com/go-task/task/releases/download/v${TASK_VERSION}"
    curl -sSfL -o "$WORK/task_checksums.txt" "$base/task_checksums.txt"
    local sum
    sum="$(grep " task_${platform}.tar.gz\$" "$WORK/task_checksums.txt" | cut -d' ' -f1)"
    download "$base/task_${platform}.tar.gz" "$WORK/task.tar.gz" "$sum"
    mkdir -p "$WORK/task"
    tar -xzf "$WORK/task.tar.gz" -C "$WORK/task"
    install -m 0755 "$WORK/task/task" "$BIN_DIR/task"
}

install_uv() {
    local target
    target="${ARCH}-$([ "$OS" = Darwin ] && echo apple-darwin || echo unknown-linux-gnu)"
    local base="https://github.com/astral-sh/uv/releases/download/${UV_VERSION}"
    local sum
    sum="$(curl -sSfL "$base/uv-${target}.tar.gz.sha256" | cut -d' ' -f1)"
    download "$base/uv-${target}.tar.gz" "$WORK/uv.tar.gz" "$sum"
    tar -xzf "$WORK/uv.tar.gz" -C "$WORK"
    install -m 0755 "$WORK/uv-${target}/uv" "$BIN_DIR/uv"
    install -m 0755 "$WORK/uv-${target}/uvx" "$BIN_DIR/uvx"
}

install_lychee() {
    local target
    target="${ARCH}-$([ "$OS" = Darwin ] && echo apple-darwin || echo unknown-linux-gnu)"
    local url="https://github.com/lycheeverse/lychee/releases/download/lychee-v${LYCHEE_VERSION}/lychee-${target}.tar.gz"
    download "$url" "$WORK/lychee.tar.gz" "$(lychee_sha256 "$target")"
    mkdir -p "$WORK/lychee" &&
        tar -xzf "$WORK/lychee.tar.gz" -C "$WORK/lychee" &&
        install -m 0755 "$(find "$WORK/lychee" -type f -name lychee)" "$BIN_DIR/lychee"
}

lychee_state() { # -> installed | differs | absent
    if ! have lychee; then
        echo absent
    elif [ "$(lychee --version 2>/dev/null)" = "lychee ${LYCHEE_VERSION}" ]; then
        echo installed
    else
        echo differs
    fi
}

LYCHEE_OUTCOME="" # what --install did with lychee, for the report

offer_lychee() {
    local question
    case "$(lychee_state)" in
        installed) return 0 ;;
        absent) question="Install lychee ${LYCHEE_VERSION} into $BIN_DIR (only for task markdown:check)?" ;;
        differs) question="Your lychee is not ${LYCHEE_VERSION}, the version CI uses. Install that into $BIN_DIR?" ;;
    esac
    if [ ! -t 0 ]; then
        LYCHEE_OUTCOME="skipped: no terminal to ask (rerun --install in a terminal)"
    elif ask "$question"; then
        if install_lychee; then
            echo "  installed lychee ${LYCHEE_VERSION}"
            LYCHEE_OUTCOME="installed by this run"
        else
            LYCHEE_OUTCOME="install failed; see docs/DEVELOPMENT.md to install it by hand"
        fi
    else
        LYCHEE_OUTCOME="declined; left as it was"
    fi
}

if [ "$INSTALL" = 1 ]; then
    INSTALL_STEP=1
    if ! have curl || ! have python3; then
        echo "--install needs curl and python3" >&2
        exit 1
    fi
    WORK="$(mktemp -d)"
    mkdir -p "$BIN_DIR"
    echo "Installing user-local tools into $BIN_DIR"
    if [ "$(stylua --version 2>/dev/null)" != "stylua ${STYLUA_VERSION}" ]; then
        install_stylua && echo "  installed stylua ${STYLUA_VERSION}"
    fi
    if ! have task; then
        install_task && echo "  installed task ${TASK_VERSION}"
    fi
    if ! have uv; then
        install_uv && echo "  installed uv ${UV_VERSION}"
    fi
    if [ "$(git -C "$ROOT" config user.email || true)" != "$NOREPLY_EMAIL" ]; then
        git -C "$ROOT" config user.email "$NOREPLY_EMAIL"
        echo "  set this checkout's commit email to $NOREPLY_EMAIL"
    fi
    if have uv; then
        (cd "$ROOT" && uv sync --locked --all-packages --quiet) && echo "  synced the Python projects"
    fi
    offer_lychee
    offer_skills
    INSTALL_STEP=0
fi

# ---------------------------------------------------------------- checks

platform_label="$OS $ARCH"
[ "$WSL" = 1 ] && platform_label="$platform_label (WSL)"
echo "ESOExporter development environment: $platform_label"

section "Required for the checks (task check)"
for tool in git python3 task luajit lua5.1 luacheck stylua uv node npm; do
    if have "$tool"; then
        case "$tool" in
            stylua)
                version="$(stylua --version 2>/dev/null)"
                if [ "$version" = "stylua ${STYLUA_VERSION}" ]; then
                    ok "$version"
                else
                    missing "stylua ${STYLUA_VERSION} (found '$version'; CI uses ${STYLUA_VERSION})"
                    LOCAL_MISSING=1
                fi
                ;;
            python3)
                if python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then
                    ok "$(python3 --version)"
                else
                    missing "python3 3.11 or later (found $(python3 --version 2>&1))"
                fi
                ;;
            node)
                if node -e 'const [a] = process.versions.node.split(".").map(Number); process.exit(a >= 26 ? 0 : 1)'; then
                    ok "node $(node --version)"
                else
                    missing "node 26 or later (found $(node --version 2>&1); see https://nodejs.org)"
                fi
                ;;
            luajit) ok "$(luajit -v 2>&1 | head -1)" ;;
            lua5.1) ok "$(lua5.1 -v 2>&1 | head -1)" ;;
            *) ok "$tool ($(command -v "$tool"))" ;;
        esac
    else
        case "$tool" in
            node | npm) missing "$tool (Node 26 or later: https://nodejs.org)" ;;
            *) missing "$tool" ;;
        esac
        case "$tool" in
            stylua | task | uv) LOCAL_MISSING=1 ;;
            luajit | lua5.1 | luacheck) SYSTEM_MISSING=1 ;;
        esac
    fi
done

# The browser the TypeScript browser test drives. Only its presence is checked; after a Playwright
# update, the test itself says if another version is needed.
if [ "$OS" = Darwin ]; then
    browsers="$HOME/Library/Caches/ms-playwright"
else
    browsers="${XDG_CACHE_HOME:-$HOME/.cache}/ms-playwright"
fi
browsers="${PLAYWRIGHT_BROWSERS_PATH:-$browsers}"
if compgen -G "$browsers/chromium_headless_shell-*" >/dev/null; then
    ok "Playwright Chromium"
else
    missing "Playwright Chromium: run 'npm ci && npx playwright install chromium' in exporters/typescript"
fi

section "Pull requests and Claude Code"
if have gh; then
    if gh auth status >/dev/null 2>&1; then
        ok "gh is logged in"
    else
        missing "gh login: run 'gh auth login'"
    fi
    if git config --get-all credential.https://github.com.helper 2>/dev/null | grep -q "gh auth git-credential"; then
        ok "git pushes over HTTPS through gh"
    else
        missing "gh as git's credential helper: run 'gh auth setup-git' (worktree sessions cannot push otherwise)"
    fi
else
    missing "gh (GitHub CLI)"
fi
email="$(git -C "$ROOT" config user.email || true)"
if [ "$email" = "$NOREPLY_EMAIL" ]; then
    ok "commit email is the noreply address"
else
    missing "commit email: run 'git config user.email $NOREPLY_EMAIL' (found '${email:-none}')"
    FIXABLE=1
fi
if have claude; then
    ok "claude ($(claude --version 2>/dev/null | head -1))"
else
    note "claude (Claude Code) not on PATH; only needed for agent sessions"
fi
# An optional item (lychee, a skill) counts toward offering --install unless this run already asked
# about it and was told no (or had no terminal to ask): declining is a choice, not a failure.
optional_fixable() {
    case "$1" in
        "" | "install failed"*) FIXABLE=1 ;;
    esac
}
for name in "${SKILLS[@]}"; do
    state="$(skill_state "$name")"
    outcome="$(get_outcome "$name")"
    case "$state" in
        installed) ok "skill $name in $CLAUDE_DIR/skills${outcome:+ ($outcome)}" ;;
        absent)
            optional_fixable "$outcome"
            note "skill $name not installed (optional; ${outcome:-tools/dev-setup.sh --install offers it})" ;;
        differs)
            optional_fixable "$outcome"
            note "skill $name differs from tools/claude-skills/$name (${outcome:-tools/dev-setup.sh --install offers to update it})" ;;
    esac
done

section "Markdown link check (optional)"
case "$(lychee_state)" in
    installed) ok "lychee ${LYCHEE_VERSION}${LYCHEE_OUTCOME:+ ($LYCHEE_OUTCOME)}" ;;
    absent)
        optional_fixable "$LYCHEE_OUTCOME"
        note "lychee not installed (optional, for task markdown:check; ${LYCHEE_OUTCOME:-tools/dev-setup.sh --install offers it})" ;;
    differs)
        optional_fixable "$LYCHEE_OUTCOME"
        note "lychee is not ${LYCHEE_VERSION}, the version CI uses (${LYCHEE_OUTCOME:-tools/dev-setup.sh --install offers it})" ;;
esac

section "Game and reference material (optional; see docs/DEVELOPMENT.md)"
live=""
candidates=()
if [ -n "${ESO_LIVE_DIR:-}" ]; then
    candidates+=("$ESO_LIVE_DIR")
elif [ "$WSL" = 1 ]; then
    for dir in /mnt/c/Users/*/Documents/"Elder Scrolls Online"/live \
        /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live; do
        candidates+=("$dir")
    done
elif [ "$OS" = Darwin ]; then
    candidates+=("$HOME/Documents/Elder Scrolls Online/live")
else
    # Steam (Proton) prefixes; 306130 is the game's Steam app id.
    suffix="steamapps/compatdata/306130/pfx/drive_c/users/steamuser/Documents/Elder Scrolls Online/live"
    candidates+=("$HOME/.steam/steam/$suffix" "$HOME/.local/share/Steam/$suffix"
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/$suffix")
fi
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
    note "game folder not found; set ESO_LIVE_DIR to it (the folder named live)"
elif [ -d "$live/AddOns" ]; then
    ok "game folder: $live"
else
    ok "game folder: $live (no AddOns folder yet; task deploy asks to create it)"
fi
docs_found=0
for doc in "$ROOT/docs/ESOUIDocumentationP51.txt" "$ROOT/docs/ESOUIDocumentationP50_2.txt"; do
    if [ -f "$doc" ]; then
        ok "API documentation: $doc"
        docs_found=1
    fi
done
[ "$docs_found" = 1 ] || note "no ESO API documentation file found (download from https://wiki.esoui.com/APIVersion#live_API_version, free ESOUI account needed; see docs/DEVELOPMENT.md)"
# Reference checkouts sit beside the primary checkout, which from a worktree is not $ROOT.
common_dir="$(git -C "$ROOT" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$ROOT/.git")"
reference="$(dirname "$(dirname "$common_dir")")/CharacterMarkdown"
if [ -d "$reference/.git" ]; then
    ok "CharacterMarkdown checkout: $reference"
else
    note "no CharacterMarkdown checkout at $reference (read-only reference)"
fi

# ---------------------------------------------------------------- summary

section "Summary"
if [ -n "$MISSING_LIST" ]; then
    list_items "$C_MISS" "MISSING" "$MISSING_LIST"
fi
if [ -n "$NOTE_LIST" ]; then
    list_items "$C_NOTE" "note   " "$NOTE_LIST"
fi
if [ -z "$MISSING_LIST$NOTE_LIST" ]; then
    printf '  %snothing missing, no notes%s\n' "$C_OK" "$C_OFF"
fi
echo
if [ "$MISSING" -gt 0 ]; then
    printf '%s%s required item(s) missing.%s\n' "$C_MISS" "$MISSING" "$C_OFF"
    if [ "$SYSTEM_MISSING" = 0 ]; then
        : # nothing to install from the package manager
    elif [ "$OS" = Linux ]; then
        echo "System packages (Debian, Ubuntu, WSL): sudo apt-get install -y luajit lua5.1 lua-check"
    else
        echo "System packages (macOS, Homebrew): brew install luajit luarocks && luarocks install luacheck"
        echo "  Homebrew has no Lua 5.1; see docs/DEVELOPMENT.md."
    fi
    [ "$LOCAL_MISSING" = 0 ] || echo "User-local tools (StyLua, Task, uv): tools/dev-setup.sh --install"
    STATUS=1
elif [ -n "$NOTE_LIST" ]; then
    printf "%sEverything required is in place%s (see the notes above). Run 'task check' to confirm.\n" "$C_OK" "$C_OFF"
    STATUS=0
else
    printf "%sEverything required is in place.%s Run 'task check' to confirm.\n" "$C_OK" "$C_OFF"
    STATUS=0
fi

# Offer --install once, from a check-only run. The --install run never offers again: if it cannot
# fix something (a failed download, say), it reports it and stops, and you rerun it yourself after
# fixing the cause. That way a failure cannot turn into a prompt loop.
if [ "$FIXABLE" = 1 ]; then
    echo
    if [ "$INSTALL" = 1 ]; then
        printf '%s--install did not fix everything above.%s Fix the cause, then run tools/dev-setup.sh --install again.\n' "$C_NOTE" "$C_OFF"
    elif [ -t 0 ] && [ -t 1 ] && ask "Run tools/dev-setup.sh --install now to fix what it can (user-local tools, commit email, lychee, skills; it asks before lychee and each skill)?"; then
        echo
        exec "$0" --install --bin-dir "$BIN_DIR"
    else
        echo "To fix what it can later: tools/dev-setup.sh --install"
    fi
fi
exit "$STATUS"
