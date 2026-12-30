# Development environment

How to set up a machine to work on ESOExporter, on your own or with Claude Code.
`tools/dev-setup.sh` checks everything below and can install the user-local tools; this guide
explains what it checks and covers what it cannot do for you.

## Quick start

```sh
git clone https://github.com/choatej/ESOExporter.git   # in any directory you like
cd ESOExporter
tools/dev-setup.sh                 # check only; lists what is missing
sudo apt-get install -y luajit lua5.1 lua-check   # Debian, Ubuntu, WSL (see below for macOS)
tools/dev-setup.sh --install       # StyLua, Task and uv into ~/.local/bin; uv sync; commit email;
                                   # asks before installing lychee and the deploy-eso-addon skill
task check                         # what CI runs except the Markdown checks, and the API name check
task markdown:check                # the Markdown lint and link check (needs lychee)
task api:check                     # game names against the API documentation (skips without it)
lua5.1 tests/lua/run.lua           # the specs under stock Lua 5.1 too
```

The script ends with a summary of everything missing (red) and every note (yellow); it colors
its output only on a terminal, and not when `NO_COLOR` is set. If a check-only run finds
something `--install` can fix, it offers to run `--install` right away (answer no to do it later).
The offer is made once: if `--install` then fails, it tells you to fix the cause and rerun
`tools/dev-setup.sh --install` yourself.

Run the `sudo apt-get` line in your own terminal. A command typed with `!` in Claude Code, or
run by a Claude Code session, has no terminal to ask for a password and fails with "a terminal
is required to read the password". `tools/dev-setup.sh` needs no password and works from either.

`--install` never uses `sudo`. It writes to `~/.local/bin` (or `--bin-dir`), this checkout's git
config and `.venv`, and, only if you say yes, the skill under `~/.claude`. It downloads pinned releases and checks
their SHA-256 checksums. Make sure `~/.local/bin` is on your `PATH`.

## Supported systems

| System | How |
|---|---|
| Linux | Directly. CI's `lua` and `repo-hygiene` jobs run on Ubuntu. |
| Windows | WSL 2 with Ubuntu. Clone into the Linux file system (such as your home directory), not under `/mnt/c`, for speed. The game's folder is reachable at `/mnt/c/Users/<you>/Documents/Elder Scrolls Online/live`. |
| macOS | Homebrew for LuaJIT and Luacheck; Lua 5.1 needs building (below). The setup and deploy scripts have been run on macOS. |

## Tools

| Tool | Used for | Version | Linux, WSL | macOS |
|---|---|---|---|---|
| git, curl, Python 3.11+ | everything; `task hygiene` is standard-library Python | any recent | system packages | Xcode tools, Homebrew |
| [Task](https://taskfile.dev) | `task check` and the other tasks in `Taskfile.yml` | 3.54.0 (`--install`) | `--install` | `--install` |
| LuaJIT | offline Lua specs (`task test`) | 2.1 | `apt install luajit` | `brew install luajit` |
| Lua 5.1 | the specs again under stock Lua, closer to the game | 5.1.5 | `apt install lua5.1` | build from [lua.org](https://www.lua.org/ftp/) (`make macosx`) *(verify)*; CI runs it either way |
| Luacheck | `task lint` | any | `apt install lua-check` | `brew install luarocks && luarocks install luacheck` |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | `task format`, `task format:check` | **0.20.0, the version CI pins**; other versions format differently | `--install` | `--install` |
| [uv](https://docs.astral.sh/uv/) | the Python projects in `exporters/python` and `tools` (it fetches Python and the dev tools itself) | 0.13.7 (`--install`) | `--install` | `--install` |
| [Node.js](https://nodejs.org) (`node`, `npm`, `npx`) | the TypeScript post-processor in `exporters/typescript` (`task ts:check`, part of `task check`), and `task markdown:check` | 26 or later; CI uses 26 | [packages](https://nodejs.org/en/download) | `brew install node` |
| Chromium for [Playwright](https://playwright.dev) | the browser test of the built post-processor (`task ts:check`) | the one the locked `@playwright/test` expects | in `exporters/typescript`: `npm ci && npx playwright install chromium`; if system libraries are missing, `sudo npx playwright install-deps chromium` | the same, without `install-deps` |
| [lychee](https://github.com/lycheeverse/lychee) | `task markdown:check`, the link check; only for Markdown changes | 0.24.2, the version CI uses | `--install` (asks first) | `--install` (asks first) |
| [gh](https://cli.github.com) | pull requests, `task hygiene:prs` | any | [packages](https://github.com/cli/cli/blob/trunk/docs/install_linux.md) | `brew install gh` |

The versions pinned in `tools/dev-setup.sh` are bumped by hand. StyLua must stay equal to the
version in `.github/workflows/ci.yml`. lychee is optional: the script only notes a missing or
different version, and `--install` asks before installing it. Keep its pin equal to the version
the CI job's `lychee-action` runs.

## Git and GitHub

```sh
gh auth login
gh auth setup-git          # git pushes over HTTPS through gh
git config user.email 401076+choatej@users.noreply.github.com   # in this checkout; --install does it
```

`gh auth setup-git` is needed for Claude Code as well: a background session works in an
isolated git worktree and is not allowed to pass its own credential helper to `git push`, so
git must already know how to authenticate.

## The game

- **Game folder** (holds `AddOns/` and `SavedVariables/`):
  - Windows: `Documents\Elder Scrolls Online\live` (OneDrive may move `Documents`).
  - WSL: the same folder under `/mnt/c/Users/<you>/`.
  - macOS: `~/Documents/Elder Scrolls Online/live`.
  - Linux (Steam, Proton): inside the game's Proton prefix,
    `~/.steam/steam/steamapps/compatdata/306130/pfx/drive_c/users/steamuser/Documents/Elder Scrolls Online/live`
    (also under `~/.local/share/Steam` or the Flatpak Steam folder) *(verify)*.

  `tools/dev-setup.sh` looks in these places; set `ESO_LIVE_DIR` if yours is elsewhere, and then
  only that folder is used.
- **Deploying** the add-ons copies `src/LibExportStore`, `src/ESOExporterData` and
  `src/ESOExporter` into `AddOns/`, then `/reloadui` in game. `task deploy` does it
  (`tools/deploy.sh`, which finds the game folder as above; `task deploy -- --dry-run` previews).
  If the game folder has no `AddOns` folder yet, it asks before creating it.
- **API documentation.** ZOS publishes `ESOUIDocumentation.txt` with each API version. Download
  it from the ESOUI wiki's [API version page](https://wiki.esoui.com/APIVersion#live_API_version)
  (the "live API version" section). **The files require a free ESOUI account**; register and log
  in at esoui.com first. Keep copies in
  `docs/` named `ESOUIDocumentationP<nn>.txt` (for example `ESOUIDocumentationP51.txt` for API
  101051; a re-dump of the same version gets a suffix, as in `ESOUIDocumentationP50_2.txt`). They
  are git-ignored (`docs/ESOUIDocumentation*.txt`); the first line of each names its API version.

## Working with Claude Code

Install [Claude Code](https://claude.com/claude-code) and start sessions from the primary
checkout with the prompt in "Starting a session" in `CLAUDE.md`. Everything a session needs
from the repository is tracked (`CLAUDE.md`, the docs, the `open-pr` skill under
`.claude/skills/`). These are per machine and do **not** move with the repository, so copy or
recreate them on a new machine (`<primary>` is wherever you cloned the repository):

| Item | Where | Notes |
|---|---|---|
| Tools above | `PATH` | A session runs `tools/dev-setup.sh` and reports gaps; it should not install tools unasked. |
| `deploy-eso-addon` skill | `~/.claude/skills/deploy-eso-addon/` | Personal, global skill (used in other add-on repositories too) that deploys any add-on after backing up what it replaces to `~/eso-addon-backups/`. Its source is tracked in `tools/claude-skills/deploy-eso-addon/`; `tools/dev-setup.sh --install` asks whether to install it, or to update a copy that differs (the old copy goes to `~/.claude/skill-backups/`). Saying no is fine: in this repository `task deploy` does the job without it. Edit the tracked copy, then rerun `--install` on each machine. |
| `gh` login and credential helper | `~/.config/gh`, git config | See "Git and GitHub". |
| Claude Code memory for this project | `~/.claude/projects/<path-of-checkout>/memory/` | Keyed by the checkout's absolute path: if that differs on the new machine, copy the files into the folder for the new path. |
| Private notes | `<primary>/.local/` | Git-ignored, primary checkout only. |
| Reference checkouts | `<primary>/../CharacterMarkdown`, `<primary>/../cm-dump-<date>/` | Read-only sources listed in `CLAUDE.md`. The dump holds real character data: copy it privately, never commit it. |
| ESO API documentation | `docs/ESOUIDocumentationP<nn>.txt` | See "The game". |

Background sessions work in `.claude/worktrees/<name>/` (git-ignored) on their own branch and
can read, but not write, the primary checkout's `.local/`.

## Platforms and CI

CI runs the Lua job (LuaJIT, Lua 5.1, Luacheck, StyLua) and the hygiene job on Ubuntu, and the
Python job on Ubuntu (two Python versions). The TypeScript and Markdown jobs run on Ubuntu. The Python
tests run on Windows and macOS once a day (`.github/workflows/nightly.yml`). Linux players need no extra CI
job:

- **The add-on** runs inside the game's own Lua 5.1, which is the same on every platform. On
  Linux the game is the Windows client under Proton, so it behaves as on Windows, including
  where it writes SavedVariables (inside the Proton prefix) and the file it writes.
- **The Python post-processor** is already tested on Linux, and Linux is the strictest of the
  three for file names (case-sensitive), which the Ubuntu hygiene job also checks.
- **What differs on Linux** is only where the game folder is. When a post-processor learns to
  find SavedVariables on its own, give that lookup unit tests for every platform's paths (a
  fake home directory), which run on any CI runner.
