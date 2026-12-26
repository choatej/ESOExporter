# Project plan

The work still ahead, as an order and not a schedule. How the system fits together is in
[ARCHITECTURE.md](ARCHITECTURE.md), and what led up to 0.1.0 is in [HISTORY.md](HISTORY.md).
Update this file in the pull request that completes or changes a row of the roadmap. When a
milestone is finished, move what is worth keeping to the history and delete the rest.

## Working agreements

- Everything reaches `main` through a squash-merged pull request; see
  [CONTRIBUTING.md](../CONTRIBUTING.md), including stacked pull requests.
- Every code pull request carries its own tests, and in-game behaviour is verified in game and
  noted in the pull request.
- Real SavedVariables files and personal data never enter the repository.
- Deploy to the game with `task deploy`, not by ad hoc copying.

## Milestones

The numbering continues from the 0.1.0 milestones.

### M8: ESOUI listing

0.1.0 is out as an alpha GitHub pre-release. This milestone takes it to ESOUI.

*Exit:* the add-on is installable from ESOUI.

- **Download link** (`feat/download-link`). Point to the post-processor from the settings screen
  and the listing, so a user can find it without knowing about GitHub.
- **Platform support**, before the listing (`feat/platform-support`):
  - In-game checks on Steam Deck (including the settings screen in gamepad mode), Linux and macOS,
    and the macOS and Steam paths marked *(verify)* in [DEVELOPMENT.md](DEVELOPMENT.md).
    LibAddonMenu panels may not be reachable in gamepad mode *(verify)*, so check that early;
    another handheld may stand in for a Steam Deck.
  - A repository that is friendly to developers on macOS and Windows, native and WSL 2. Known
    places to start: the setup and deploy tools are bash scripts, Windows is supported only through
    WSL 2, the macOS paths are untested, and `tools/deploy.sh` ignores an `ESO_LIVE_DIR` that has
    no `AddOns` folder. Proposed: port the scripts to Python rather than keep PowerShell copies,
    and try the Lua tools on native Windows first.
  - Which SavedVariables folder the public test server uses, and what `GetWorldName` returns there.
  - The viewer in Safari.
- **The listing itself**, created by hand:
  - The zip ships `LICENSE`; if the upload is rejected for it, use a comment-only `license.lua`
    that no manifest lists. Describe any other non-code file (changelog,
    `LibExportStore/README.md`), and check that the listing may link to the web tool.
  - Say that the add-on is English only for now, and that LibAddonMenu and LibAsync are optional.
  - Then add the ESOUI topic and badges to the repository.
- **User guide.** Read it and [TOPICS.md](TOPICS.md) against the add-on, and add two screenshots:
  `SavedVariables` showing both files, and the ESO-Hub Build Editor with an imported link. They go
  in `docs/images/` as PNG under about 200 KB, cropped, with alt text and a caption, and show no
  real names.
- **Command line topic selection** (`feat/cli-topics`; wanted, does not gate the listing).
  `esoexport` takes a list of topics and writes only those, so a user can give an AI assistant only
  what a question needs. Proposed: the same ids as `/eox save`, a group covering everything under
  it; an unknown id is an error; a topic the file does not hold is warned about, and it is an error
  when none are left. To decide: the option's syntax, how it applies to the ESO-Hub link, and
  whether the viewer gets the same choice.
- **PyPI** (`ci/pypi`, deferred): trusted publishing from a `pypi` environment.

Separate from this milestone: [API 101052](PLAN_101052.md)
([issue #96](https://github.com/choatej/ESOExporter/issues/96)).

### M9: Ease of use

Fewer steps between playing and reading the export. Not a release gate.

*Exit:* a user goes from the game to the viewer without looking for a file, and can choose the
rich view.

- An opt-in save of the light topics at logout (`EVENT_PLAYER_DEACTIVATED`). *(Verify that a save
  made there reaches the file.)* It never drops another server's or account's export.
- A launcher, shipped with the GitHub release, that finds the SavedVariables file and opens the
  viewer with it loaded, through the page's `preloaded` slot. Windows first. The page it writes
  holds the user's data, so it must say so and offer redaction. It must not run at sign-in or in
  the background. CI tests it on Windows and the user guide covers it.
- Rich output, as an option: links for items, sets and skills, emojis and a richer layout, in both
  post-processors, whose output stays identical. The lean view stays. Choose the sites the links go
  to when the work starts. CharacterMarkdown's link builders are a reference; port only what
  `git log` shows is the maintainer's own.
- To consider: compare exports over time or between characters.
- To consider: make a warning such as "dropped the stored export" harder to miss.

### M10: Internationalization and localization

*Exit:* a user of a chosen language sees the add-on and the viewer in it.

- Move user-facing text in the add-on and the post-processors into string tables.
- Translate into the languages chosen at the start, including names for ids in the reader's
  language, and decide whether `meta` should record the game client's language.
- Decide what of the user guide and the listing is translated, and who reviews translations.

### Not scheduled

- Topics not yet exported: outfit selection, guild nameplate, Alliance War veterancy
  (`GetUnitVeterancyRank` and the `GetCurrentVeterancySeason...` functions), riding, armory builds,
  outfit styles, DLC access, world progress, location and item set collections.
- Build-site formats beyond ESO-Hub.
- Publishing `LibExportStore` on its own, once a second consumer exists or its API is stable.
- ESOUI upload automation and release candidates.
- A launcher for macOS and Linux.
- Asking ESOUI for an exception to ship the viewer in the add-on's download.

## Pull request roadmap

### Milestone status

| Milestone | Name | Needs | State |
|---|---|---|---|
| M8 | ESOUI listing | none | in progress |
| M9 | Ease of use | none | not started |
| M10 | Internationalization and localization | M8 | not started |

### Pull requests

Every pull request opened after the 0.1.0 history (above #120) is a row, with a link once it
exists. Planned work has no number until its pull request is opened.

**Milestone work**, in delivery order.

| PR | Title | Milestone | State |
|---|---|---|---|
| planned | Link to the download from the settings screen (`feat/download-link`) | M8 | planned |
| planned | Platform support on macOS, Windows, Linux and Steam Deck (`feat/platform-support`) | M8 | planned |
| planned | Write only chosen topics from the Python command line (`feat/cli-topics`) | M8 | planned |
| planned | PyPI trusted publishing (`ci/pypi`) | M8 | planned |
| planned | Opt-in save of the light topics at logout (`feat/logout-save`) | M9 | planned |
| planned | Launcher that opens the viewer with the saved data (`feat/launcher`) | M9 | planned |
| planned | Optional rich output: links, emojis and layout (`feat/rich-output`) | M9 | planned |
| planned | String tables in the add-on and post-processors (`feat/i18n`) | M10 | planned |
| planned | Translations and translated names (`feat/l10n`) | M10 | planned |

**Housekeeping.** Tooling and docs changes that belong to no milestone.

| PR | Title | State |
|---|---|---|
| [#121](https://github.com/choatej/ESOExporter/pull/121) | Move finished 0.1.0 planning into a history document (`docs/post-0.1.0-cleanup`) | open |

## Kickoff notes for the next step

Replace this section when the next step's pull request merges. Before writing anything, ask the
maintainer the questions below in one batch, each with a recommendation.

**Next: M8.** 0.1.0 was released on 2026-12-26, and the maintainer confirmed that the hosted viewer
loads a real export and saves output from it. **Merging a release pull request publishes with no
further question.**

Ask:

1. Which M8 item next? Recommendation: `feat/download-link` (released as 0.1.1, which also tests a
   normal version bump), then the platform checks, then the listing.
2. What should the settings screen's download link open? Recommendation: the hosted viewer,
   <https://choatej.github.io/ESOExporter/>, which needs no download. The game may only be able to
   show or open a web address *(verify)*.

The nightly run of 2026-12-26 passed on Windows; its macOS job was never given a runner. Check that
a later run passed there before merging a release pull request.

Both release tokens expire ([CI_AND_RELEASES.md](CI_AND_RELEASES.md)).

The ESO API documentation files (git-ignored, `docs/ESOUIDocumentationP51.txt` and
`P50_2.txt`) are only in the primary checkout's `docs/`; read them by absolute path from a
worktree, and say if they are missing before relying on any game function.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| SavedVariables size or load time grows with exports | Report size, opt-in heavy topics, login reminder, clear command |
| Game updates change API results | Raw storage, `meta` records versions, per-extractor error isolation |
| Two post-processors drift apart | Shared schema, golden fixtures, identical-output test, generated models |
| LibAddonMenu panel not reachable in gamepad mode (unchecked) | Fall back to a small custom panel |
| Personal data leaks through fixtures or reports | Scrubbed fixtures only; `.gitignore` rules; redaction option |

## Open decisions

- The name of the export library (`LibExportStore`, kept for now).
- UESP's build format: only after asking UESP ([BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md)).
