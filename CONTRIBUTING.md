# Contributing to ESOExporter

Thanks for your interest. The project is young, so the best first step is to open
an issue to discuss what you want to change.

## Development environment

See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md). In short: run `tools/dev-setup.sh` to see
what is missing, install it, then `task check`.

## Workflow

`main` is protected: nothing is committed to it directly.

1. Branch from an up-to-date `main`, using a short prefix:
   `feat/…`, `fix/…`, `docs/…`, `chore/…`, `refactor/…`, `test/…`.
2. Commit in small steps. Messages follow
   [Conventional Commits](https://www.conventionalcommits.org/)
   (`feat(addon): add topic selection`).
3. Push the branch and open a pull request against `main`. Fill in the template.
4. Merge with **squash** only. Merge commits and rebase merges are disabled, so
   the PR title and description become the commit on `main`. Write the title as
   a Conventional Commit.
5. Branches are deleted after merge. Update your local copy:

   ```sh
   git switch main
   git pull          # fast-forward only
   git branch -d <branch>
   ```

## Stacked pull requests

When a change depends on an open pull request, branch from that pull request's
branch and open the new pull request **against the parent branch**, not `main`.
Say "stacked on #N" in the description. Merge in order, parent first:

1. Squash-merge the parent. GitHub deletes its branch and retargets the child to `main`.
2. In the child branch, merge `main` (no rebase) and push:

   ```sh
   git fetch
   git merge origin/main
   git push
   ```

   Expect conflicts in any file the child changed after the parent added it. Git
   sees the parent's squashed copy on `main` and the child's copy (the parent's
   content plus the child's edits) as two different additions. The child's copy
   is the right one, **provided `main`'s copy is exactly what the parent
   contained**, meaning the parent was not changed during review. Check that
   first, then keep the child's files:

   ```sh
   git diff <parent-branch-tip> origin/main --stat   # must print nothing
   git checkout --ours -- <conflicted files>
   git add <conflicted files>
   git commit
   ```

   If the diff is not empty, the parent changed after the child was created, and
   keeping the child's files would discard those changes. Merge them by hand instead.
3. Check that `git diff origin/main --stat` lists only the child's own changes,
   then squash-merge it.

## Repository layout

```text
src/ESOExporter/       the add-on (folder name must match its manifest name)
src/ESOExporterData/   the data add-on that owns the export file
src/LibExportStore/    the export library (own manifest, IsLibrary)
schema/                the versioned data contract, topic tree and golden fixtures
exporters/python/      Python post-processor
exporters/typescript/  default post-processor (the viewer)
tools/                 development scripts, not shipped
tests/lua/             offline Lua tests
docs/                  design, plan, roadmap, history, user guide and development notes
```

## Code style

- **Lua** targets ESO's Lua 5.1: no `goto`, no 5.2+ features. Formatting is
  [StyLua](https://github.com/JohnnyMorganz/StyLua) (`stylua.toml`) and linting is
  [Luacheck](https://github.com/lunarmodules/luacheck) (`.luacheckrc`).
- **Python**: `exporters/python` and `tools` are [uv](https://docs.astral.sh/uv/) projects in one
  workspace. Each is formatted with Black, linted with Ruff, type checked with Pyrefly and tested
  with pytest.
- **TypeScript**: `exporters/typescript` is an npm project, formatted with Prettier, linted with
  ESLint (typescript-eslint's type-aware rules), type checked with `tsc` in strict mode, tested with
  Vitest and bundled with esbuild. `tsc` is TypeScript 7. typescript-eslint cannot use it yet, so
  the `typescript` package name is an alias for the 6.0 compatibility package
  (`@typescript/typescript6`) and the compiler is installed as `@typescript/native`.
- Add-ons cannot write files, and a SavedVariables string must stay under 2000
  characters; keep both in mind when touching storage code.

## Tests

You need [Task](https://taskfile.dev), LuaJIT, StyLua, Luacheck,
[uv](https://docs.astral.sh/uv/) and [Node.js](https://nodejs.org) 26 or later on your path.

```sh
task check    # formatting, lint, and the Lua, Python and TypeScript tests
task format   # apply formatting
task test     # Lua tests only; see tests/README.md
task test:python   # Python tests, including schema validation (needs uv)
task python:check  # Python format check, lint, type check and tests
task python:models # generate the data models from the schema (python:check does this too)
task ts:check      # TypeScript models, format check, lint, type check, tests and browser bundle
task ts:format     # apply Prettier
task package       # add-on zip, wheel and sdist into dist/, and test the installed wheel
```

CI runs the same checks (`.github/workflows/ci.yml`): on a pull request, those for what
it changed; on `main`, all of them. The PR title must be a Conventional Commit. For behaviour that cannot be tested offline,
describe how you verified it in game and which game version you used.

## Reporting bugs

Open an issue with the template. Include the add-on version and the game's API
version (`/script d(GetAPIVersion())`). Do not paste SavedVariables files that
contain personal data.

## Licensing

By contributing you agree your contribution is licensed under the
[MIT License](LICENSE).
