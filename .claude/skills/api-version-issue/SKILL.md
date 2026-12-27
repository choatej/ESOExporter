---
name: api-version-issue
description: Create or complete an ESOExporter issue for a new ESO API version, with the update number, release date and API changes links. Use when asked to open, fill in, update or tidy an issue about a new API version, game update or PTS build.
---

# API version issue (ESOExporter)

The `API version` workflow opens these issues (`tools/scripts/check_api_version.py`), titled
`API <version> is on PTS` or `API <version> is live`. That script owns the layout: change it there,
not in one issue.

1. Look for an existing issue: `gh issue list --state all --search "API in:title"`. Never open a
   second one with the same title.
2. If there is none, run `python3 tools/scripts/check_api_version.py` to see what the mirror
   reports. To open the issue, `gh workflow run api-version.yml`; do not write it by hand.
3. Fill in the fields that say `not known yet`, from a web search:
   - **Release date:** prefer an announcement by ZOS. If only other sites give a date, add
     `(expected, per <link>)`.
   - **ZOS patch notes:** link the official PTS or live patch notes for that game version.

   Leave `not known yet` where nothing is found. Do not guess. `wiki.esoui.com` refuses automated
   fetches, so keep its link without reading it.
4. Keep the other fields and their order. Save with `gh issue edit <number> --body-file <file>`.
