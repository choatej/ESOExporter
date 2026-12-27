---
model: sonnet
name: open-pr
description: Open a pull request for ESOExporter work, including every bookkeeping step the project requires (checks, changelog, plan rows, handoff docs, and the second push that adds the PR's own number). Use whenever you are about to commit, push or open a PR in this repository, or when asked to "open a PR", "ship this" or "finish the step".
---

# Open a pull request (ESOExporter)

<!-- Steps are numbered across sections and cited by number, so: -->
<!-- markdownlint-disable MD029 -->

The rules behind this are in `CLAUDE.md` ("Git workflow") and `CONTRIBUTING.md`. This skill is the
order to do them in. The part that gets forgotten is the plan row, because the PR number does not
exist until the PR is opened: **open the PR, then add its row, then push again.**

Never commit or push to `main`, never rebase, never merge unless asked, never change repository
settings or secrets.

## 1. Before committing

1. **Branch from current `origin/main`** (`git fetch`, then branch; fast-forward only). Prefixes:
   `feat/ fix/ docs/ chore/ refactor/ test/ ci/`. If the work depends on an open PR, stack on it
   as `CONTRIBUTING.md` describes.
2. `git config user.email 401076+choatej@users.noreply.github.com` (never the personal address).
3. **Run the checks that apply**, and fix what they report:
   - always: `task hygiene`
   - Lua changed: `task check` **and** `lua5.1 tests/lua/run.lua` (they differ)
   - Python changed: `task python:check`
   - TypeScript changed: `task ts:check`
   - Markdown changed: `task markdown:check`
   - code that touches the game: describe the in-game check and the game version in the PR body
4. **Update the docs in the same PR** (skip a file only if it truly does not apply):
   - not `CHANGELOG.md`: release-please generates it from the PR title, so write the title for players
   - `docs/ARCHITECTURE.md` if the design changed
   - `docs/PROJECT_PLAN.md` (the next release only; later ones go in `docs/ROADMAP.md`): the pull request tables
   - if this PR finishes a step: `CLAUDE.md` "Where we are" and the plan's "Kickoff notes" for the
     step after it

## 2. Commit and open

5. Commit with a Conventional Commit message ending with the co-author trailer from the session
   instructions. The **PR title** is a Conventional Commit too (`feat(addon): ...`); it becomes the
   squash commit and the `pr-title` check enforces it. The scope is optional; if given, it must be
   one of those the `pr-title` job in `.github/workflows/ci.yml` lists: `addon`, `lib`, `schema`,
   `python`, `web`, `tools`, `ci`, `docs`, `release`, `plan`, `deps`, `deps-dev`.
6. Push with `-u` and open the PR with `gh pr create`. The body says what and why, how it was
   checked, any "stacked on #N", and ends with the attribution line from the session instructions.
   To change a PR's body later, use
   `gh api -X PATCH repos/{owner}/{repo}/pulls/<number> -F body=@<file>`: `gh pr edit` failed here
   with a "Projects (classic)" deprecation error (2026-12-20).

## 3. After opening: the PR's own row

7. Add this PR's row to `docs/PROJECT_PLAN.md` with its number and link:
   - milestone work: replace its `planned` row in the milestone table, state `merged`
   - housekeeping: add a row to the housekeeping table, state `merged`

   The row says `merged` from the start: it is only read on `main` once the PR has merged. Also
   **fix any row that is stale** (`open` for a merged PR, or `merged` for one closed unmerged).
8. Run `task hygiene:prs`. It compares the plan's rows with GitHub and lists stale states and PRs
   with no row. Fix what it reports.
9. Commit (`docs(plan): ...`) and push to the same branch. Do not open a second PR for this.
10. Report the PR link, what was checked, and anything the maintainer must do (merge, settings).

## After the maintainer merges

`git switch main && git pull --ff-only`, delete the branch. The PR's row already says `merged`.
