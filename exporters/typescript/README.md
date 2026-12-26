# The default post-processor (TypeScript)

Reads an ESOExporter SavedVariables file and produces the normalized model, the same one the
Python tool produces (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md), section 3.4). It also writes
the Python tool's Markdown view, ESO-Hub links and redacted export, in a browser page, which shows
the same view as HTML and can save it as one file. The
expected files in `schema/fixtures/expected/` come from the Python tests
(`UPDATE_EXPECTED=1`, see [its README](../python/README.md)).

Needs Node 26 or later.

```sh
npm ci
npx playwright install chromium   # once, for the browser test
npm run check    # generate the models, format check, lint, type check, test, build, browser test
```

`task ts:check` at the repository root does the same.

`npm run build` writes one self-contained file, `dist/esoexporter.html`. Open it in a browser and
choose or drop your `ESOExporterData.lua`. The file is read in the page and not uploaded: the page's
Content-Security-Policy stops it from fetching, posting or loading anything.

The page has an empty `<script type="text/plain" id="preloaded"></script>`. A tool that writes the
base64 of a SavedVariables file into it gets a page that opens with that data shown. Such a page
holds the user's data.

## Sample outputs

Made from every scrubbed real fixture combined into one character:

| File | What it is |
|---|---|
| [samples/build.md](samples/build.md) | The Markdown view |
| [samples/build.redacted.md](samples/build.redacted.md) | The same, redacted |
| [samples/esohub.txt](samples/esohub.txt) | The ESO-Hub Build Editor link |
| [samples/export.json](samples/export.json) | The normalized model as JSON (large, mostly skills) |

A test fails if they fall out of date; `npx vitest run -u tests/samples.test.ts` rewrites them.
