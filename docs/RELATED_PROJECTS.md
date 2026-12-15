# Related projects

Notes on other people's work: what is useful to ESOExporter and when to look at it again. Nothing
listed here is a dependency, and nothing was copied from it.

## ESO Log Tail

[brainsnorkel/eso-live-encounterlog-sets-abilities](https://github.com/brainsnorkel/eso-live-encounterlog-sets-abilities)
is a desktop app that summarizes fights from the game's `Encounter.log`. Reviewed 2026-12-14 at
commit `93d916b`, by reading it; none of its code was run. Its code is MIT. Its icons and art belong
to ZeniMax and are not covered by that license.

### To revisit

| When | What | Where in that repository |
|---|---|---|
| M7.5 food check, and before the ESO-Hub food field is trusted (M8) | Food and drink effect ids, instead of guessing from "clickable bonus effect" | `data/buffs/food_drink.json`, `scripts/generate_food_buffs.py` |
| M8, release workflow | Release steps: dry run, beta first, tag, then check what was published | `.claude/skills/release/SKILL.md`, `scripts/release.py` |
| When stacked PRs conflict on `CHANGELOG.md` | One changelog fragment per change, gathered at release, with a CI check | `changelog.d/README.md`, `.github/workflows/changelog.yml` |
| Any change to `open-pr` | A critical review of each PR by a reviewer that did not write it, every finding answered before merge | `AGENTS.md` |
| Each game update | A report of ids that stopped appearing after a patch, as renumbering candidates | `scripts/check_data_staleness.py` |
| If an output links set or skill names (M9 or later) | ESO-Hub page maps generated from its sitemaps, with the set name aliases | `data/esohub/`, `scripts/generate_esohub_links.py`, `docs/research/esohub-icons-and-tooltips.md` |

### Details

- **Food and drink.** The table holds 92 ids (49 food, 43 drink), each with the stats it raises. It
  is generated from the [LibFoodDrinkBuff](https://www.esoui.com/downloads/info1902-LibFoodDrinkBuff.html)
  add-on (version 19), so go to the library and check its license before using the data. It lists
  `68411`, the effect in our `effects.lua` fixture, as a food that raises all maximums. It says
  nothing about the vampire stage ids (`135397`, `135399`), which are still unconfirmed.
- **ESO-Hub.** The research note measured how names map to page slugs, and describes an
  undocumented tooltip API. ESO-Hub states no terms for that API, so ask them before using it.
- **UESP.** Its export is keyed by game ids, but it blocks heavy use (their skill records an HTTP
  403 after ten quick requests). Fetch once, cache, and never query it from a shipped tool.

### Not useful here

- The two asset skills (`refresh-ability-icons`, `export-esobuild-assets`) are Windows-only and
  extract art from the game client. ESOExporter ships no game art. ZeniMax's
  [Terms of Service](https://account.elderscrollsonline.com/en-us/terms-of-service) restrict copying
  game content without written authorization (seen quoted in search results, not read directly), so
  settle that before ever adding icons.
- Its release skill merges with a merge commit. This repository is squash only.
