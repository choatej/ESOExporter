# The default post-processor (TypeScript)

Reads an ESOExporter SavedVariables file and produces the normalized model, the same one the
Python tool produces (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md), section 3.4). It also writes
the Python tool's Markdown view, ESO-Hub links and redacted export, in a browser page. The
expected files in `schema/fixtures/expected/` come from the Python tests
(`UPDATE_EXPECTED=1`, see [its README](../python/README.md)).

Needs Node 22.12 or later.

```sh
npm ci
npm run check    # generate the models, type check, test, bundle for the browser
```

`task ts:check` at the repository root does the same.

After a build, open `dist/esoexporter.html` in a browser and choose or drop your
`ESOExporterData.lua`. The file is read in the page and not uploaded. The page needs the
`esoexporter.js` beside it; one self-contained file is not built yet.

## Sample outputs

Made from every scrubbed real fixture combined into one character:

| File | What it is |
|---|---|
| [samples/build.md](samples/build.md) | The Markdown view |
| [samples/build.redacted.md](samples/build.redacted.md) | The same, redacted |
| [samples/esohub.txt](samples/esohub.txt) | The ESO-Hub Build Editor link |
| [samples/export.json](samples/export.json) | The normalized model as JSON (large, mostly skills) |

A test fails if they fall out of date; `npx vitest run -u tests/samples.test.ts` rewrites them.
