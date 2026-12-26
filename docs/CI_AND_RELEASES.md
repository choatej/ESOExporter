# CI and release plan

Status: **draft, for the maintainer's review.** The CI workflow is implemented (
<https://github.com/choatej/ESOExporter/pull/10>), with its `package` job, and so are release-please, the release workflow and the Pages deployment
(except PyPI, and nothing has been released through them yet). It is
delivered as the pull requests in the table at the end, and the decisions it needs are in
"Decisions". Anything marked *(verify)* is an assumption to check before relying on it.

## Principles

- `main` is protected and squash-only, so **the pull request title is the commit**
  that release tooling reads. Titles are Conventional Commits and CI enforces it.
- Versions come from commits (semver), never from hand edits. A person decides *when*
  to release by merging a release pull request; nothing publishes on its own.
- One build produces every artifact. Publishing steps only upload what that build made.
- Workflows use least privilege, pin third-party actions to commit SHAs (Dependabot
  keeps them current), and never use `pull_request_target`. Fixtures and
  SavedVariables from outside contributors are untrusted data.

## Continuous integration

A single workflow, `ci.yml`, on `pull_request`, on pushes to `main` and on `workflow_dispatch`. Jobs are
independent so a failure names its cause. Their names become the required status checks
on `main`, enforced by the repository ruleset "main checks" (the maintainer's setting; the
workflow does not change repository settings). The `python` job names include the matrix
versions, so changing the matrix means updating the ruleset's required checks too.

| Job | Runs | Notes |
|---|---|---|
| `pr-title` | Conventional Commits check on the PR title | Allowed types: `feat fix perf revert docs chore test refactor build ci style`. Scopes: `addon lib schema python web tools ci docs release plan deps deps-dev` |
| `dependency-review` | On pull requests, fails one that adds or updates to a dependency with a known vulnerability, development dependencies included | |
| `lua` | StyLua check, Luacheck, offline specs under **LuaJIT and stock Lua 5.1** | Both, because they differ (see `CLAUDE.md`). Same commands as `task check` |
| `python` | `uv sync --locked --all-packages`; then Black check, Ruff, Pyrefly and pytest (with coverage for the exporter) in `exporters/python` and `tools` | Matrix: Python 3.11 and 3.13 (lowest and newest supported) on Linux. Windows and macOS are tested nightly (below) |
| `typescript` | In `exporters/typescript`: generate the models, Prettier check, ESLint, `tsc`, Vitest, build the page, and test it in headless Chromium | Node 26. Also `task ts:check` |
| `package` | `tools/scripts/build_packages.py --check`: build the add-on zip, the wheel and the sdist, then install the wheel and convert a fixture with it | Catches packaging breakage before a release. Uploads them as workflow artifacts (7 days). Also `task package` |
| `markdown` | `markdownlint-cli2` (config `.markdownlint-cli2.jsonc`) and an offline `lychee` check of links and anchors between files (`lychee.toml`) | Also `task markdown:check` |
| `repo-hygiene` | `tools/scripts/check_hygiene.py`: manifest checks, personal-data guard | Standard library only; also `task hygiene`. See below |

**Manifest checks** (a script, unit tested): each add-on folder name equals its
manifest file name; every file listed in a manifest exists; `## Title`, `## APIVersion`
and `## AddOnVersion` are present and numeric; no `## APIVersion` is older than the floor
(`API_VERSION_FLOOR` in `check_hygiene.py`); and `## DependsOn` and `## OptionalDependsOn` name
only known add-ons; and `## AddOnVersion` equals the value derived from `## Version`
(`add_on_version` in `check_hygiene.py`).

**Personal-data guard**: fails if a tracked file matches paths `.gitignore` already
blocks, or if a fixture contains an `@account` name or a character name not on the
allow list of invented names, `schema/fixtures/allowed-names.txt`. Add a name there
when a new fixture needs one. This is a backstop for the scrubbing rule, not a
replacement for it.

**Only what changed, on pull requests.** A `changes` job asks
[`tj-actions/changed-files`](https://github.com/tj-actions/changed-files) what the pull request
touched, and the `lua`, `python` and `package` jobs, among others, do their work only when
something they depend on is in it. The path lists are in `ci.yml` and follow what each job reads rather than its language: the
Python tests read `schema/` and `src/`, so those trigger them too, and any workflow change
triggers both. `pr-title`, `repo-hygiene` and the link check always run.

The linters that judge one file at a time (StyLua, Luacheck, Black, Ruff and `markdownlint`) read
only the files the pull request added or changed, and every file when their config or a workflow
changed. Tests, type checks and the TypeScript bundle always cover everything, since a change to
one file can break another. So do the link check and `repo-hygiene`, which compare files.

- Every other event runs everything. A pre-release trigger, when it is added, does too.
- A skipped job still passes under its own name, because its *steps* are skipped. The ruleset
  requires each name, and a matrix job skipped as a whole never reports them.
- If change detection fails, everything runs.

**Nightly.** `nightly.yml` runs Pyrefly and pytest with Python 3.12 on Windows and macOS once a
day, and on demand (`workflow_dispatch`), because the tool is a desktop utility but those runners
are too slow for every pull request. Its jobs are not required checks and the release gate does not
wait for them, so look at the last nightly run before merging a release pull request.

What CI cannot do: run the game. In-game behaviour stays a manual check, recorded in
the PR template with the game version.

Also configured with CI: Dependabot for GitHub Actions, the uv project and
the npm project (weekly, grouped), and a CI badge in the README, which `CLAUDE.md` allows once a
workflow exists.

A second workflow, `api-version.yml`, runs daily and on `workflow_dispatch`. It reads the API
version from the README on the `live` and `pts` branches of
[esoui/esoui](https://github.com/esoui/esoui), a community-run mirror of the game's UI source, and
opens an issue assigned to the maintainer when either is past the manifest's `## APIVersion`: one
for PTS and one for live, each only once. It is not a required check. The mirror can trail a patch,
and GitHub turns scheduled workflows off after 60 days without repository activity.

## Versioning

- **Semantic Versioning, driven by Conventional Commits** through
  [release-please](https://github.com/googleapis/release-please). It reads the squash commits on
  `main`, keeps a standing **release pull request** up to date with the next version
  and changelog, and on merge creates the tag and the GitHub release.
- Bump rules: `feat` is a minor bump, `fix`, `perf` and `revert` are patch bumps, a
  `!` or a `BREAKING CHANGE:` footer is a major bump. Other types do not release.
  While the version is 0.x, breaking changes bump the minor and features bump the
  patch (`bump-minor-pre-major`, `bump-patch-for-minor-pre-major`), so 1.0.0 is a
  deliberate decision made by setting it explicitly.
- A schema change that breaks readers (new `meta.schema`) is a breaking change and is
  written as one.
- **One repository version** for the add-on, the data add-on, `LibExportStore`, and the
  Python and web tools, tagged `vX.Y.Z`. They ship together, so one number is the least
  confusing for users. If `LibExportStore` is published on its own, it moves to a
  second release-please package with its own tags.
- The first release is **0.1.0** (set with `initial-version`, since release-please
  would otherwise start at 1.0.0), cut when milestone M8 is met. Until then the release
  pull request simply stays open and accumulates.
- **Where the version lives.** The release pull request edits these, using
  `x-release-please-version` markers where the format allows:
  - each add-on manifest's `## Version: X.Y.Z`;
  - `exporters/python/pyproject.toml` (`version`) and `uv.lock`;
  - `exporters/typescript/package.json` and `package-lock.json`, from which the viewer takes
    the version it shows;
  - `CHANGELOG.md` (generated; see Decisions).
- **How it is wired** (`ci/release-please`): `release-please-config.json` and
  `.release-please-manifest.json` (empty, so `initial-version` applies) at the root; the workflow
  `release-please.yml` runs on pushes to `main` with `RELEASE_PLEASE_TOKEN`. The release PR is
  titled `chore(release): X.Y.Z` (the `pr-title` check allows that scope) and the GitHub release is
  a draft with the tag created at once (`draft`, `force-tag-creation`), for `ci/release-artifacts`
  to attach files and publish. Manifests, `ESOExporter.lua` and `pyproject.toml` carry
  `x-release-please` markers (in a manifest, `#` comment lines around `## Version`, since a trailing
  comment would become part of the value); the two `package.json` files are edited by JSON path. The
  workflow's second job, on the release branch, runs `tools/scripts/sync_versions.py` for
  `## AddOnVersion` and `uv lock` for `uv.lock`, and commits the result with the same token. It
  also runs `tools/scripts/carry_notes.py`: text under `## [Unreleased]` in `CHANGELOG.md` replaces
  the generated notes for the version, in the file and in the release PR body (which becomes the
  release notes). This is how the hand-written 0.1.0 notes are carried; with nothing under
  `[Unreleased]` it does nothing, and it is safe to repeat.
- **`## AddOnVersion`** is an integer the game compares, so it must grow with the
  semver. Derive it as `major * 10000 + minor * 100 + patch` (0.1.0 is 100, 1.2.3 is
  10203). A script computes it, the `repo-hygiene` job checks the manifests agree, and
  the release pull request includes the updated value.
- `## APIVersion` is not part of semver. It is bumped by a `fix(addon):` or
  `chore(addon):` commit after checking the changelog for the new game update, and
  the game version it was verified on goes in the PR.

## Release process

**Alpha** (decided 2026-12-26). Releases are published with GitHub's pre-release flag, and the
README, user guide and 0.1.0 notes say alpha. Version numbers stay plain (`0.1.0`), with no suffix.
GitHub's `/releases/latest` address skips pre-releases, so link to `/releases`. Leaving alpha means
removing `--prerelease` from `release.yml` and that wording.

1. Work merges to `main` through squash-merged PRs with conventional titles.
2. release-please keeps the release PR current. Reviewing it is the changelog review.
3. The maintainer merges the release PR. That creates tag `vX.Y.Z` and a draft GitHub release.
   **The merge is the only confirmation** (decided 2026-12-24): everything after it is automatic,
   so merge only when the version is ready to be public.
4. In the same workflow run (events created with the default token do not start other workflows),
   `release-please.yml` calls `release.yml`, which has three jobs:
   - `release-gate` (`tools/scripts/release_gate.py`): waits for CI and CodeQL on the tagged commit,
     then fails on any open Dependabot, code scanning or secret scanning alert, or if it cannot read
     them;
   - `release-build`: builds every file from the tag, with no secrets and no write permission, and
     writes `SHA256SUMS`;
   - `release-publish`: attests the files, attaches them to the draft and publishes it
     as a pre-release (alpha, see below).

   Then `release-pages` calls `pages.yml` ("GitHub Pages" below).
5. If a job fails, the release stays a draft. Fix the cause and re-run the failed jobs, or run the
   `Release` workflow by hand with the tag. It refuses a release that is already published. If only
   the Pages deployment failed, the release is already public: run the `Pages` workflow by hand.

PyPI publishing is not part of this yet (deferred 2026-12-24). Release candidates are not built.

Hotfixes are the same flow: a `fix:` commit, then the release PR.

## Artifacts on each GitHub release

| Artifact | What | Why |
|---|---|---|
| `ESOExporter-X.Y.Z.zip` | The add-on package: top-level folders `ESOExporter/`, `ESOExporterData/` and `LibExportStore/`, each with its manifest, plus `LICENSE` in each folder and the changelog in `ESOExporter/`, so nothing loose lands in `AddOns` (ESOUI's rules name only lua, xml and dds, but license files are common in published add-ons; fall back to a comment-only `license.lua` if rejected). No post-processor | This is what players unzip into `Documents/Elder Scrolls Online/live/AddOns`, and what ESOUI hosts. Folder names equal manifest names. No `.git`, tests, docs or tooling |
| `esoexporter-X.Y.Z-py3-none-any.whl` and `esoexporter-X.Y.Z.tar.gz` | The Python post-processor | Also what will go to PyPI |
| `esoexporter-viewer-X.Y.Z.html` | The default post-processor as one self-contained file | Open it in a browser, offline, nothing to install |
| `SHA256SUMS` | Checksums of all of the above | Verification |
| Build provenance attestations | GitHub artifact attestations for each file | Proves the files came from this workflow |
| Release notes | The changelog section for the version | From release-please |

GitHub also attaches the source archives automatically.

Libraries the add-on depends on (LibAsync, LibAddonMenu-2.0, and so on) are **not
bundled**; they are optional (declared in `## OptionalDependsOn`) and installed from ESOUI
like any other add-on. `LibExportStore` is bundled as a sibling folder until it has its own
listing.

## Distribution channels

| Channel | What goes there | How |
|---|---|---|
| GitHub Releases | Everything above | Automatic, from the release workflow |
| ESOUI | `ESOExporter-X.Y.Z.zip`, with the changelog and the supported API version | The first listing is created by hand (it needs the listing id and description). Updates are uploaded by hand at first; automate through ESOUI's author API token if it supports uploads *(verify)*. Minion and other managers read ESOUI, so this is how most players update |
| PyPI (not yet; deferred 2026-12-24) | The wheel and sdist as `esoexporter` (the name was unregistered on 2026-11-22) | **Trusted publishing** (OIDC), from a protected `pypi` environment that needs the maintainer's approval. No API tokens stored |
| GitHub Pages | A hosted copy of the web tool, `index.html` | The add-on's ZIP cannot carry the tool, so this is the shortest route for players. Deployed by `pages.yml` to <https://choatej.github.io/ESOExporter/>; empty until the first release. The file still works offline and never sends data anywhere |

## GitHub Pages

The site is one file: the viewer of a published release, as `index.html`. `pages.yml` builds
nothing. It downloads `esoexporter-viewer-X.Y.Z.html` from the release, checks that `release.yml`
attested it, and deploys it. `release.yml` calls it after publishing, so Pages changes only with a
release.

- **One-time setup, before the first release:** Settings > Pages > Build and deployment > Source:
  **GitHub Actions**. Without it the deployment fails; the release itself is still published.
- GitHub makes the `github-pages` environment, which by default accepts deployments only from
  `main`. A release runs on `main`; when running the workflow by hand, leave the branch as `main`.
- To repeat a deployment, or to go back to an earlier release's viewer, run the `Pages` workflow
  with that release's tag.

## Post-processor packaging

**Python tool.** A standard wheel and sdist, attached to the release; PyPI comes later (deferred).
`tools/scripts/build_packages.py` builds them from a temporary copy of the project that also
holds the schema and the generated models; a plain `uv build` leaves out the schema. It installs the
`esoexport` command with `uv tool install` or `pipx install` and the wheel's path; once it is on PyPI,
the name `esoexporter` will do, as will `uvx`. It
declares `requires-python >=3.11` and depends only on `jsonschema`. A standalone
executable (PyInstaller or similar) is not planned: the audience can run Python, and
frozen binaries add platform builds and antivirus noise. Revisit if users ask.

**Default (web) tool.** One self-contained HTML file with its script, styles and the
schema inlined, no external requests, no network access. This matches the
architecture: the SavedVariables file never leaves the machine, and a single file can
be saved, emailed or opened from a USB stick, including on a Steam Deck. A build
step (`exporters/typescript`) inlines the sources into that file; a CI test loads the built file
in a headless browser against the shared fixtures and compares the normalized output
with the Python tool's. A Content-Security-Policy in the file forbids network access,
so the claim is enforced rather than promised.

Both consume `schema/v1/export.schema.json` from the same tag, so they cannot drift
from the add-on they were released with.

## Security and supply chain

- Workflow permissions default to `contents: read`; jobs request more only where
  needed (`contents: write`, `id-token: write` and `attestations: write` for the publish job,
  `pages: write` and `id-token: write` for the Pages deployment).
- Third-party actions are pinned to full commit SHAs. `uv.lock` is committed and CI
  uses `--locked`.
- Vulnerability scanning. In the repository settings (turned on 2026-12-13): Dependabot
  alerts and security updates for known vulnerabilities in dependencies, secret scanning with
  push protection, and CodeQL default setup for the TypeScript, Python and workflow code.
  CodeQL does not analyze Lua, so the add-on itself is not scanned.
- **The scans gate a release** (decided 2026-12-13). The release job publishes nothing while
  there is an open Dependabot, CodeQL or secret scanning alert, or unless CI and CodeQL passed
  on the tagged commit. Dependency review runs only on pull requests, so for a release the
  Dependabot alerts stand in for it. A dismissed alert does not block; dismiss with a reason.
  The alerts are read with a separate read-only token, `RELEASE_SCAN_TOKEN` ("Release scan
  token" below), since the workflow token is not relied on to read all three.
- **Documentation gates a release** (decided 2026-12-13): the user guide in the M8 milestone of
  [PROJECT_PLAN.md](PROJECT_PLAN.md) is written and matches the version being released. A job
  cannot judge that, so the maintainer confirms it by merging the release PR. The guide also
  carries its screenshots (decided 2026-12-20; the list is in the plan), with no personal data in
  them.
- The release job builds from the tagged commit in a clean runner. Attestations and
  `SHA256SUMS` let anyone check a download.
- Pull requests opened with the default token do not trigger CI, so required checks would
  never run on them. release-please therefore uses a fine-grained personal access token
  ("Release PR token" below).

## Release PR token

release-please opens its pull requests with a token, and pull requests made with the default
`GITHUB_TOKEN` do not start CI, so the required checks would never run on them. The workflow uses
a **fine-grained personal access token** stored as the repository secret `RELEASE_PLEASE_TOKEN`
(decided 2026-12-19). GitHub has no API to create one, so you make it in the browser; the script
checks and stores it.

Create it at <https://github.com/settings/personal-access-tokens/new> (signed in as the
repository owner):

| Field | Value |
|---|---|
| Token name | `ESOExporter release-please` |
| Resource owner | `choatej` |
| Expiration | 90 days or longer; when it expires release PRs stop being opened, so put the date in your calendar |
| Repository access | **Only select repositories**, then `choatej/ESOExporter` and nothing else |
| Repository permissions: Contents | **Read and write** (release-please pushes the release branch and tags) |
| Repository permissions: Pull requests | **Read and write** (it opens and updates the release PR and labels it) |
| Repository permissions: Metadata | Read-only (GitHub adds this itself) |
| Everything else, and all account permissions | No access |

Issues write is not needed: release-please's labels are applied to pull requests, which the
pull request permission covers. If the first run says it cannot create a label, add **Issues:
Read and write** and nothing more.

Then store it:

```sh
tools/set-release-token.sh           # prompts, input hidden
tools/set-release-token.sh --check   # only check the token
```

The script refuses a classic token, checks that the token is valid, can read the repository and
can push, and that it can read pull requests, and only then runs `gh secret set
RELEASE_PLEASE_TOKEN`. It never prints the token. Your own `gh` login needs admin rights on the
repository to set a secret. It cannot confirm the Pull requests write grant without opening a
pull request, so the first release-please run is the real test.

Without the script, the same by hand: `gh secret set RELEASE_PLEASE_TOKEN --repo
choatej/ESOExporter` and paste the token, or Settings > Secrets and variables > Actions > New
repository secret. Rotate it by creating a new token and storing it the same way.

## Release scan token

A second fine-grained token, stored as `RELEASE_SCAN_TOKEN`, that can only read alerts. Without it
`release-gate` fails and nothing is published. Create it as above, with these differences:

| Field | Value |
|---|---|
| Token name | `ESOExporter release scan` |
| Repository access | **Only select repositories**, then `choatej/ESOExporter` |
| Repository permissions: Dependabot alerts | Read-only |
| Repository permissions: Code scanning alerts | Read-only |
| Repository permissions: Secret scanning alerts | Read-only |
| Everything else | No access (GitHub adds Metadata read-only itself) |

```sh
tools/set-release-token.sh --scan           # checks it can read all three, then stores it
tools/set-release-token.sh --scan --check   # only check
```

It expires like the other token; put the date in your calendar.

## Decisions

1. **Changelog.** Generated by release-please from commit messages (decided 2026-12-19). It
   replaced the hand-kept changelog when `ci/release-please` landed, so PR titles carry the
   user-facing wording: write them for users. Only the 0.1.0 notes are still hand-written
   (see "How it is wired").
2. **One version** for the repository, as above.
3. **Release PR token.** A fine-grained personal access token (decided 2026-12-19); a GitHub App
   if the repository is ever shared with other maintainers.
4. **Python matrix.** As in the table (decided 2026-12-19). Windows and macOS moved from
   pull requests to a nightly run (decided 2026-12-26).
5. **ESOUI automation.** Manual uploads first; revisit when the API is checked.
6. **GitHub Pages copy** of the web tool. Wanted (2026-12-13); published from the release by
   `pages.yml` (`ci/pages`). Still to do: link it from the ESOUI listing *(verify external links are allowed)*.
7. **Release candidates.** None for 0.1.0 (decided 2026-12-19).

## Pull requests

These are rows of the pull request roadmap in [PROJECT_PLAN.md](PROJECT_PLAN.md), which
is where their numbers and links go once they are opened.

| Branch | Title | Milestone | State |
|---|---|---|---|
| `ci/workflow` | CI workflow, PR title check, Dependabot, README badge ([#10](https://github.com/choatej/ESOExporter/pull/10)); the checks are required by the ruleset | housekeeping | merged |
| `feat/packaging` | Add-on and Python packaging, an install test of the built wheel, and manifest checks, with tests ([#93](https://github.com/choatej/ESOExporter/pull/93)) | M8 | merged |
| `ci/release-please` | release-please config, version markers, `AddOnVersion` derivation, changelog switch ([#103](https://github.com/choatej/ESOExporter/pull/103)) | M8 | merged |
| `ci/release-artifacts` | Release workflow: gate, build, checksums, attestations, upload, publish ([#107](https://github.com/choatej/ESOExporter/pull/107)) | M8 | merged |
| `ci/pypi` | PyPI trusted publishing from a `pypi` environment (deferred 2026-12-24) | M8 | planned |
| `ci/pages` | Publish the viewer to GitHub Pages from the release ([#117](https://github.com/choatej/ESOExporter/pull/117)) | M8 | merged |
| `feat/web-packaging` | Single-file build and headless browser test of the web tool ([#67](https://github.com/choatej/ESOExporter/pull/67)) | M6 | merged |

The CI workflow is independent of the product work and worth doing before more code
lands, so every later pull request is checked. The packaging and release rows can follow
any time before M8.
