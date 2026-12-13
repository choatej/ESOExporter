/**
 * The sample outputs in samples/, for people to read. They come from every scrubbed real fixture
 * combined into one character. After a deliberate change, rewrite them with
 * `npx vitest run -u tests/samples.test.ts` and review the diff.
 */

import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { expect, test } from "vitest";
import { esohubLink } from "../src/esohub.ts";
import type { Topics } from "../src/generated/models.ts";
import { toMarkdown } from "../src/markdown.ts";
import { loadExport, toJson, type Export } from "../src/model.ts";
import { redact } from "../src/redact.ts";

const REAL = join(import.meta.dirname, "../../../schema/fixtures/real");

function combined(): Export {
  const exports = readdirSync(REAL)
    .filter((name) => name.endsWith(".lua"))
    .sort()
    .map((name) => loadExport(readFileSync(join(REAL, name))).export);
  const characters = exports.flatMap((each) => Object.entries(each.characters ?? {}));
  const [id, first] = characters[0]!;
  const topics: Topics = Object.assign({}, ...characters.map(([, character]) => character.topics));
  return { meta: exports[0]!.meta, characters: { [id]: { name: first.name, topics } } };
}

test("the sample outputs are current", async () => {
  const data = combined();
  const link = esohubLink(Object.values(data.characters!)[0]!.topics)!;
  const samples = {
    "export.json": toJson(data),
    "build.md": toMarkdown(data),
    "build.redacted.md": toMarkdown(redact(data)),
    "esohub.txt": `${link.url}\n`,
  };
  for (const [name, content] of Object.entries(samples)) {
    await expect(content).toMatchFileSnapshot(`../samples/${name}`);
  }
});
