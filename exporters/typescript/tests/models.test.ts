/** The generated data models follow the schema (scripts/gen-models.mjs). */

import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterAll, beforeAll, expect, expectTypeOf, test } from "vitest";
import { generate, SCHEMA_DIR } from "../scripts/gen-models.mjs";
import type * as models from "../src/generated/models.ts";

let temporary: string;
beforeAll(() => {
  temporary = mkdtempSync(join(tmpdir(), "esoexporter-models-"));
});
afterAll(() => rmSync(temporary, { recursive: true, force: true }));

// Checked by `tsc`, not at run time.
test("a topic entry keeps the entry's fields and narrows its data", () => {
  type Entry = models.CharacterIdentityEntry;
  expectTypeOf<keyof Entry>().toEqualTypeOf<"kind" | "timestamp" | "data" | "report">();
  expectTypeOf<Entry["data"]>().toEqualTypeOf<models.CharacterIdentity>();
  expectTypeOf<Entry["report"]>().toEqualTypeOf<models.Report>();
});

test("every topic has a named entry", async () => {
  const outDir = join(temporary, "all");
  expect(await generate({ outDir })).toBe(true);
  const output = readFileSync(join(outDir, "models.ts"), "utf8");
  const envelope = JSON.parse(readFileSync(join(SCHEMA_DIR, "export.schema.json"), "utf8"));
  for (const id of Object.keys(envelope.$defs.topics.properties)) {
    expect(output).toMatch(new RegExp(`"${id}"\\?: \\w+Entry;`));
  }
});

test("regenerates only when the schema changes", async () => {
  const schemaDir = join(temporary, "schema");
  const outDir = join(temporary, "changed");
  cpSync(SCHEMA_DIR, schemaDir, { recursive: true });
  expect(await generate({ schemaDir, outDir })).toBe(true);
  expect(await generate({ schemaDir, outDir })).toBe(false);

  const path = join(schemaDir, "topics/character.identity.schema.json");
  const identity = JSON.parse(readFileSync(path, "utf8"));
  identity.properties.addedField = { type: "integer" };
  writeFileSync(path, JSON.stringify(identity));

  expect(await generate({ schemaDir, outDir })).toBe(true);
  expect(readFileSync(join(outDir, "models.ts"), "utf8")).toContain("addedField?: number;");
});

test("leaves a directory it did not generate", async () => {
  const outDir = join(temporary, "mine");
  cpSync(join(SCHEMA_DIR, "topics"), outDir, { recursive: true });
  await expect(generate({ outDir })).rejects.toThrow("did not generate");
});
