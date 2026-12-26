# CLAUDE.md

Guidance for Claude Code sessions in this repository. Read this first, then
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) (the design) and
[docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md) (milestones, PR roadmap, open decisions);
[docs/CI_AND_RELEASES.md](docs/CI_AND_RELEASES.md) is the draft CI and release plan,
[docs/BUILD_SITE_FORMATS.md](docs/BUILD_SITE_FORMATS.md) is the build-site format research, and
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) sets up a machine.

## What this is

ESOExporter is an Elder Scrolls Online add-on that extracts character and account
data into nested Lua tables and gets it out through SavedVariables, plus
post-processors that format the data outside the game. It is the maintainer's
independent successor to their CharacterMarkdown fork. It shares no code with
CharacterMarkdown (README credits it as "Inspired By").

## Starting a session

The maintainer starts every session with: *"Read CLAUDE.md, ask the kickoff questions,
then do the next step."* This file is the single entry point; do this:

1. Read this file, then the docs named at the top. Run `gh pr list --state all` and
   check `git log origin/main` so you know what has merged. If an earlier PR is still
   open, stack on it per CONTRIBUTING.md.
2. Ask the questions in "Kickoff notes for the next step" in `docs/PROJECT_PLAN.md`, in
   one batch, each with a recommendation. Do not start before they are answered.
3. Do the work: branch, PR, squash only, no rebase, noreply commit email. Do not merge
   unless asked, and do not change repository settings or secrets unasked.
4. Finish by updating "Where we are" below, the plan's milestone and pull request tables and
   the kickoff notes for the work after it, in the same PR.

On a machine you have not checked yet, run `tools/dev-setup.sh` (check only) and tell the
maintainer what is missing. Do not install anything unasked; `--install` (user-local, no sudo)
and the system packages it prints are the maintainer's call. Setup is in `docs/DEVELOPMENT.md`.
The maintainer's global `deploy-eso-addon` skill is tracked in `tools/claude-skills/` (edit it
there); `--install` asks before copying it to `~/.claude/skills`, and a missing copy is only a note.

## Where we are

M0 to M4 are done. The Steam Deck gamepad-mode check of the settings screen is deferred until a
device (or another handheld as a stand-in) is available. M5 is done: the Python command line writes JSON,
Markdown and ESO-Hub links (compared with the character on ESO-Hub on 2026-12-19; see "Confirm before
release" in the plan).
M6 is done: the browser post-processor is one HTML file, tested in headless Chromium. M7 is done: every
tree topic has an extractor, checked in game. M7.5 (close-out before release) is done: the open
in-game checks were run on 2026-12-19. M8 (first release) is under way: release-please, the release workflow and the viewer's Pages
deployment are set up, and merging the release PR publishes; the plan lists what remains (the
download link, the platform checks and the ESOUI listing; PyPI is deferred). 0.1.0 is an alpha
GitHub pre-release; the platform checks come after it, before the ESOUI listing. Then M9 (ease of use) and M10 (i18n and l10n). `task package` builds the add-on zip, wheel and sdist. The release-facing docs are up to date and
the user guide is written (`docs/USER_GUIDE.md`). Merged work is in `git log` and the plan.
Keep this section short: status and decisions the code cannot explain, not a history.

Decisions made with the maintainer:

- Post-processors are core code, in `exporters/<language>/`; `tools/` is only development support.
- Keep the name `LibExportStore`. API version 101051 only. One slash command, `/esoexport` (alias
  `/eox`); add subcommands only when needed.
- The topic tree is a fresh one, nothing ported from CharacterMarkdown's config.
- Presets are applied once and then freely changed; users make none of their own.
- Export everything the API answers, not only what the default UI shows, zeros included.
- Chat messages are short, with no verbosity setting; commands in them are colored, not quoted.
- A switched-off topic is removed from the saved data by a save with no topic names.
- Stats are raw `{ stat, value, base }` lists, never maps keyed by enum id.
- Records keep raw ids; the add-on stores the game's names for them beside the records, and the
  post-processors do the lookups (ARCHITECTURE.md 4.4).
- The ESO-Hub curse comes from `GetPlayerCurseType`. The ESO-Hub link sends no food, drink, potions
  or poisons (docs/BUILD_SITE_FORMATS.md).
- The default post-processor is TypeScript in one HTML file. It ships on the GitHub release (also
  hosted on GitHub Pages), not in the add-on's download: ESOUI's rules name only lua, xml and dds files there, and we are not asking
  for an exception for now. Generated data models are never committed; each language generates its own.
- Build-site formats: ESO-Hub link first (M5, M6) with a matching preset (M4); no UESP format
  until UESP is asked.

The next step's questions and scope, and a ready-to-paste prompt for the next session,
are in "Kickoff notes" in the plan. Ask those questions first.

**Decisions that belong to the maintainer. Ask, do not decide silently:**
the export library's final name (`LibExportStore` is provisional, kept for now).

## Session handoff

- **The handoff is tracked, not a separate file.** Where we are is "Where we are"
  in this file; what to do next and what to ask the maintainer first is "Kickoff
  notes" in `docs/PROJECT_PLAN.md`. Update both, and the plan's milestone and pull
  request tables (with the PR number and link), in the PR that finishes the work, and
  write the kickoff notes for what comes after it.
  There is no handoff file to look for.
- **Private notes are optional.** Anything personal or machine-specific can go in
  `.local/`, which is git-ignored. It may not exist; do not treat that as a problem.
  Ignored files are per checkout, so a session in a git worktree does not have its
  own copy and loses anything it writes there when the worktree is removed. Use the
  **primary checkout's** directory by absolute path, `<primary>/.local/` (see
  "Source material outside this repo" for `<primary>`), and read whatever is there. A background (worktree-isolated) session can read that
  directory but the harness refuses its writes there, so it puts anything the
  maintainer should keep in its final report.

## Git workflow (strict)

- Never commit or push to `main`. Branch, open a PR, squash-merge. `main` is
  protected by the repository ruleset "main checks" (there is no classic branch
  protection): PR required, 0 approvals, review threads resolved, squash merge only,
  no force-push or deletion, no bypass actors (admins included), and the required status
  checks `pr-title`, `lua`, `typescript`, `markdown`, `dependency-review`, `repo-hygiene`, `package` and
  the two `python (ubuntu-latest, ...)` jobs. Merge
  commits and rebase merges are disabled. **Do not rebase.** Ruleset and branch settings
  are the maintainer's: do not change them unasked. If a CI job is renamed, the ruleset's
  required check names must change with it.
- Do not merge PRs unless the maintainer asks you to.
- **Use the `open-pr` skill** (`.claude/skills/open-pr/`) to open every PR. It has the order
  of the checks, the docs, and the plan row that needs the PR's own number (open, then add
  the row, then push again; `task hygiene:prs` verifies it).
- PR titles are Conventional Commits (`feat(addon): ...`); the title becomes the
  squash commit. Branch prefixes: `feat/ fix/ docs/ chore/ refactor/ test/`.
- Stacked PRs are fine; follow the procedure in CONTRIBUTING.md exactly (it
  conflicts on files the child changed after the parent added them, and the fix
  is only safe after checking `main`'s copy equals the parent's).
- Commit with the GitHub noreply address, never the maintainer's personal email:
  `git config user.email 401076+choatej@users.noreply.github.com`.
- Keep docs in the same PR as the change: `ARCHITECTURE.md`, `PROJECT_PLAN.md`
  (PR table). Do not edit `CHANGELOG.md`: release-please generates it from the PR title (the
  `[Unreleased]` 0.1.0 draft is carried into the release PR by `tools/scripts/carry_notes.py`).
- After a merge, sync local `main` (`git pull --ff-only`) and delete the branch.
- Badges and topics: no ESOUI badge or topic until an ESOUI listing exists; CI
  badge only once a workflow exists.

## Commands

Needs Task, LuaJIT, Lua 5.1, Luacheck, StyLua 0.20.0, [uv](https://docs.astral.sh/uv/) and Node 26+;
`tools/dev-setup.sh` checks them and `docs/DEVELOPMENT.md` says how to get them.

```sh
task check     # everything below but the Markdown and PR row checks, plus the API name check
task format    # apply StyLua
task test      # Lua tests only; `task test -- export` filters by spec name
task hygiene       # repo hygiene: no personal data, fixture names, manifests
task hygiene:prs   # also compare the plan's PR rows with GitHub (needs a logged-in gh)
task python:check  # Python (exporters/python and tools, a uv workspace): black, ruff, pyrefly, pytest
task test:python   # Python tests only, including schema validation
task ts:check      # TypeScript (exporters/typescript): models, Prettier, ESLint, tsc, Vitest, browser
task ts:format     # apply Prettier
task package       # add-on zip, wheel and sdist into dist/, and test the installed wheel
task markdown:check  # markdownlint and the link check (not part of task check)
lua5.1 tests/lua/run.lua   # also run under stock Lua 5.1, closer to the game
```

Run both LuaJIT and stock `lua5.1` before calling Lua work done: they differ
(for example `coroutine.create` rejects C functions on stock Lua).

## Conventions

- Lua targets ESO's Lua 5.1: no `goto`, no 5.2+ features, 4-space indent, 120 columns.
- Pure code (no game calls) is unit tested offline. Code that touches the game
  needs an in-game check, described in the PR with the game version.
- The add-on emits raw data and never formats: IDs, enums, raw item links,
  `nil` for absent values. Names and display text are resolved in post-processing.
- Every topic is added in its own PR with its schema, fixture and tests.
- Real SavedVariables files and personal data never enter the repo. Fixtures are
  scrubbed. `.gitignore` blocks the obvious paths.
- Manifest folder name must equal the manifest file name. Live API version was
  101051 (game 12.1.7) on 2026-11-14; check the current value before bumping.
- Deploy to the game with `task deploy` (`tools/deploy.sh`; `task deploy -- --dry-run`
  previews), not ad hoc copying. It writes into the maintainer's game folder, so run it only
  when asked or when the task needs an in-game check, then tell them to `/reloadui`.

## Source material outside this repo

All read-only references. Nothing here is a dependency, and any of them may be missing on a
machine. `<primary>` is the primary checkout of this repository, wherever it was cloned (from a
worktree, the parent of `git rev-parse --path-format=absolute --git-common-dir`). The other
checkouts and folders sit beside it.

- `<primary>/../CharacterMarkdown`: the maintainer's fork of upstream CharacterMarkdown
  (MIT; authors solaegis and Lewis Vavasour). Branches holding the maintainer's
  **own** earlier work, to port into this repo through PRs:
  - `feat/cmdata-model`: `tools/cmdata/` Python model of a structured export; the
    22-topic catalog is `TOPICS` in `tools/cmdata/export.py`.
  - `feat/config-tree`: `tools/cmconfig/`, `data/config/tree.json` (the topic tree
    with gate semantics, documented in `data/config/README.md`), and the Lua test framework.
  - `feat/structured-data-export`, `feat/sv-export-converter`: `ExportStore`,
    `/cm save`, and `tools/sv_export.py`.
  Read a file with `git -C <primary>/../CharacterMarkdown show <branch>:<path>`.
  Port only code authored by the maintainer (check `git log`), and review it for
  lines derived from upstream. That code encodes upstream's data shapes, so
  redesign them per "Raw data" in ARCHITECTURE.md instead of copying them.
- `<primary>/../cm-dump-2026-11-14/`: real exports from the maintainer's character,
  including a real `SavedVariables` file. Use them to design fixtures. They
  contain real character and account names, so scrub anything derived from them.
- ESO API reference (git-ignored, in the primary checkout's `docs/`): `docs/ESOUIDocumentationP51.txt`
  is for the live API 101051 and is the reference to use; `docs/ESOUIDocumentationP50_2.txt` is an
  updated copy for API 101050 and replaces the older one in CharacterMarkdown. Still confirm any
  function or constant in game before relying on it. Either may be missing on a new machine; get
  them from <https://wiki.esoui.com/APIVersion#live_API_version> (needs a free ESOUI account;
  `docs/DEVELOPMENT.md` has the details).
- The upstream-PR hold on CharacterMarkdown is a separate matter and does not
  affect this repository.

## Verified and assumed

Verified (see ARCHITECTURE.md): the game silently drops saved strings of 2000
characters or more (ZOS staff, 2020); the live API version above. Everything
marked *(verify)* in the docs is an assumption to confirm in game before relying on it.
