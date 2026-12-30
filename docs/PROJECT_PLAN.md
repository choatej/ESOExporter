# Project plan

The current effort only: the next release. Later releases are in [ROADMAP.md](ROADMAP.md), how
the system fits together is in [ARCHITECTURE.md](ARCHITECTURE.md), and finished work is in
[HISTORY.md](HISTORY.md). Update this file in the pull request that completes or changes a row.
When the release ships, move what is worth keeping to the history, delete the rest and bring the
next milestone in from the roadmap.

## Working agreements

- Everything reaches `main` through a squash-merged pull request; see
  [CONTRIBUTING.md](../CONTRIBUTING.md), including stacked pull requests.
- Every code pull request carries its own tests, and in-game behaviour is verified in game and
  noted in the pull request.
- Real SavedVariables files and personal data never enter the repository.
- Deploy to the game with `task deploy`, not by ad hoc copying.

## Current release: ESOUI listing (M8)

0.1.0 is out as an alpha GitHub pre-release. This milestone takes it to ESOUI.

*Exit:* the add-on is installable from ESOUI.

- **Download link** (`feat/download-link`). The settings screen opens the hosted viewer. The
  listing must point to it too.
- **Platform support**, before the listing (`feat/platform-support`), tracked in the
  [platform checklist](PLATFORM_CHECKS.md):
  - In-game checks on Steam Deck (including the settings screen in gamepad mode); Linux and macOS
    are done apart from an install from the release zip. The Steam paths marked *(verify)* in
    [DEVELOPMENT.md](DEVELOPMENT.md).
    LibAddonMenu panels may not be reachable in gamepad mode *(verify)*, so check that early;
    another handheld may stand in for a Steam Deck.
  - A repository that is friendly to developers on macOS and on Windows through WSL 2, the only
    supported Windows path: the setup and deploy tools stay bash scripts.
  - Which SavedVariables folder the public test server uses, and what `GetWorldName` returns there.
- **The listing itself**, created by hand:
  - The zip ships `LICENSE`; if the upload is rejected for it, use a comment-only `license.lua`
    that no manifest lists. Describe any other non-code file (changelog,
    `LibExportStore/README.md`), and check that the listing may link to the web tool.
  - Say that the add-on is English only for now, and that LibAsync is required and LibAddonMenu is optional.
  - Use `assets/icon.png` as the listing's image.
  - Then add the ESOUI topic and badges to the repository.
- **User guide.** Read it and [TOPICS.md](TOPICS.md) against the add-on.
- **Command line topic selection** (`feat/cli-topics`; wanted, does not gate the listing).
  `esoexport` takes a list of topics and writes only those, so a user can give an AI assistant only
  what a question needs. Proposed: the same ids as `/eox save`, a group covering everything under
  it; an unknown id is an error; a topic the file does not hold is warned about, and it is an error
  when none are left. To decide: the option's syntax, how it applies to the ESO-Hub link, and
  whether the viewer gets the same choice.
- **PyPI** (`ci/pypi`, deferred): trusted publishing from a `pypi` environment.

Separate from this milestone: [API 101052](PLAN_101052.md)
([issue #96](https://github.com/choatej/ESOExporter/issues/96)).

## Pull requests

Every pull request opened after the 0.1.0 history (above #120) is a row, with a link once it
exists. Planned work has no number until its pull request is opened.

**Milestone work**, in delivery order.

| PR | Title | Milestone | State |
|---|---|---|---|
| [#125](https://github.com/choatej/ESOExporter/pull/125) | Link to the download from the settings screen (`feat/download-link`) | M8 | merged |
| [#127](https://github.com/choatej/ESOExporter/pull/127) | Readable Markdown view, with item level and quality (`feat/markdown-format`) | M8 | merged |
| [#128](https://github.com/choatej/ESOExporter/pull/128) | Add the logo to the viewer, settings screen and README (`feat/scroll-logo`) | M8 | merged |
| [#129](https://github.com/choatej/ESOExporter/pull/129) | HTML view in the viewer, with a download (`feat/html-view`) | M8 | merged |
| [#131](https://github.com/choatej/ESOExporter/pull/131) | Fill the gear's item and quality cells with the quality color (`fix/quality-backgrounds`) | M8 | merged |
| [#135](https://github.com/choatej/ESOExporter/pull/135) | Require LibAsync (`feat/require-libasync`) | M8 | merged |
| planned | Platform support on macOS, Windows, Linux and Steam Deck (`feat/platform-support`) | M8 | planned |
| planned | Write only chosen topics from the Python command line (`feat/cli-topics`) | M8 | planned |
| planned | PyPI trusted publishing (`ci/pypi`) | M8 | planned |

**Housekeeping.** Tooling and docs changes that belong to no milestone.

| PR | Title | State |
|---|---|---|
| [#121](https://github.com/choatej/ESOExporter/pull/121) | Move finished 0.1.0 planning into a history document (`docs/post-0.1.0-cleanup`) | merged |
| [#122](https://github.com/choatej/ESOExporter/pull/122) | Tolerate a nightly macOS job that never gets a runner (`ci/nightly-macos-capacity`) | merged |
| [#123](https://github.com/choatej/ESOExporter/pull/123) | Record the expected release date of API 101052 (`docs/101052-release-date`) | merged |
| [#124](https://github.com/choatej/ESOExporter/pull/124) | Add a platform support checklist (`docs/platform-checklist`) | merged |
| [#130](https://github.com/choatej/ESOExporter/pull/130) | Skip the generated changelog in the Markdown lint (`ci/lint-skip-changelog`) | merged |
| [#134](https://github.com/choatej/ESOExporter/pull/134) | Add quickslot wheel saves to M9 (`docs/roadmap-quickslot-wheel`) | merged |
| [#133](https://github.com/choatej/ESOExporter/pull/133) | Mark the quality color pull request merged (`docs/plan-131-merged`) | merged |
| [#137](https://github.com/choatej/ESOExporter/pull/137) | Give API version issues a fixed layout (`feat/api-version-issues`) | merged |
| [#138](https://github.com/choatej/ESOExporter/pull/138) | Add the LibGamepad investigation to the roadmap (`docs/roadmap-libgamepad`) | merged |
| [#139](https://github.com/choatej/ESOExporter/pull/139) | Respect `ESO_LIVE_DIR` and offer to create a missing `AddOns` folder (`fix/deploy-addons-folder`) | merged |
| [#140](https://github.com/choatej/ESOExporter/pull/140) | Let a pull request mark its own plan row as merged (`chore/plan-rows-merged`) | merged |
| [#141](https://github.com/choatej/ESOExporter/pull/141) | Record the Linux platform checks (`docs/linux-platform-results`) | merged |
| [#145](https://github.com/choatej/ESOExporter/pull/145) | Record the macOS platform checks (`docs/macos-platform-results`) | merged |
| [#144](https://github.com/choatej/ESOExporter/pull/144) | Drop the CharacterMarkdown check from dev setup (`chore/dev-setup-drop-cm-check`) | merged |

## Kickoff notes for the next step

Replace this section when the next step's pull request merges. Before writing anything, ask the
maintainer the questions below in one batch, each with a recommendation.

**Next: M8, platform support** (`feat/platform-support`), following the HTML view. 0.1.1 is released. **Merging a release pull request publishes with no
further question.** The maintainer has used the hosted viewer's **Download HTML**; **Copy Markdown**
has been tried only in headless Chromium.

Ask:

1. Which systems can you check now? Recommendation: run the Windows and controller columns of the
   [platform checklist](PLATFORM_CHECKS.md) first, gamepad settings screen before the rest. Linux
   and macOS still need an install from the release zip.

The nightly run passes with a warning when GitHub has no macOS runner, so before merging a release
pull request, check that a recent run tested macOS.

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
| LibAddonMenu panel not reachable with a controller | `/eox` commands; [LibGamepad](ROADMAP.md#libgamepad) to investigate, else a small custom panel |
| Personal data leaks through fixtures or reports | Scrubbed fixtures only; `.gitignore` rules; redaction option |

## Open decisions

- The name of the export library (`LibExportStore`, kept for now).
