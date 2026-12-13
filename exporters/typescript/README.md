# The default post-processor (TypeScript)

Reads an ESOExporter SavedVariables file and produces the normalized model, the same one the
Python tool produces (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md), section 3.4). It also writes
the Python tool's Markdown view, ESO-Hub links and redacted export, as functions; the browser page
is not written yet. The expected files in `schema/fixtures/expected/` come from the Python tests
(`UPDATE_EXPECTED=1`, see [its README](../python/README.md)).

Needs Node 22.12 or later.

```sh
npm ci
npm run check    # generate the models, type check, test, bundle for the browser
```

`task ts:check` at the repository root does the same.
