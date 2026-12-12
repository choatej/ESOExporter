# The default post-processor (TypeScript)

Reads an ESOExporter SavedVariables file and produces the normalized model, the same one the
Python tool produces (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md), section 3.4). So far it
is the data layer only; the browser page is not written yet.

Needs Node 22.12 or later.

```sh
npm ci
npm run check    # generate the models, type check, test, bundle for the browser
```

`task ts:check` at the repository root does the same.
