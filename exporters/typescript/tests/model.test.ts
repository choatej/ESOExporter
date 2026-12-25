/**
 * The normalized model, and the expected output for every fixture.
 *
 * The files in schema/fixtures/expected/ are what every post-processor must produce. The Python
 * tests write them; see exporters/python/tests/test_model.py.
 */

import { readdirSync, readFileSync } from "node:fs";
import { basename, join } from "node:path";
import { describe, expect, test } from "vitest";
import { parseSavedVariables } from "../src/luadata.ts";
import { ExportError, loadExport, normalize, toJson } from "../src/model.ts";
import { exportValidator } from "../src/schema.ts";

const FIXTURES = join(import.meta.dirname, "../../../schema/fixtures");
const EXPECTED = join(FIXTURES, "expected");
const HAND_BUILT = join(FIXTURES, "hand-built/ESOExporterData.lua");
const SOURCES: Record<string, string> = {
  "hand-built": HAND_BUILT,
  ...Object.fromEntries(
    readdirSync(join(FIXTURES, "real"))
      .filter((name) => name.endsWith(".lua"))
      .map((name) => [basename(name, ".lua"), join(FIXTURES, "real", name)]),
  ),
};
const ONE = "4500000000000001";

// The fixture as the parser leaves it, loosely typed so that tests can break it.
const handBuilt = (): any => parseSavedVariables(readFileSync(HAND_BUILT))["ESOExporterData"];
const topics = (data: any): any => data.characters[ONE].topics;

describe("every fixture normalizes to the expected output", () => {
  test.each(Object.entries(SOURCES))("%s", (name, path) => {
    const output = toJson(loadExport(readFileSync(path)).export);
    // Byte for byte: key order included, which a comparison of parsed objects would not see.
    expect(output).toBe(readFileSync(join(EXPECTED, `${name}.json`), "utf8"));
    expect(exportValidator()(JSON.parse(output))).toBe(true);
  });
});

test("every expected file has a fixture", () => {
  const names = readdirSync(EXPECTED).filter((name) => name.endsWith(".json"));
  expect(names.map((name) => basename(name, ".json")).sort()).toEqual(Object.keys(SOURCES).sort());
});

test("empty tables become lists only where the schema says so", () => {
  const data = handBuilt();
  topics(data)["character.skills.lines"].data.lines[0].abilities = {};
  topics(data)["character.stats.defense"].data.stats = {};
  const result = topics(normalize(data).export);
  expect(result["character.wheels.tool"].data.slots).toEqual([]);
  expect(result["character.skills.lines"].data.lines[0].abilities).toEqual([]);
  // Through a $ref into another topic's schema file.
  expect(result["character.stats.defense"].data.stats).toEqual([]);
  expect(result["character.wheels.tool"].report.droppedList).toEqual([]);
});

test("an empty object stays an object", () => {
  const data = { meta: handBuilt().meta, account: { topics: {} }, characters: {} };
  const result = normalize(data).export;
  expect(result.account).toStrictEqual({ topics: {} });
  expect(result.characters).toStrictEqual({});
});

test("long strings are joined", () => {
  const data = handBuilt();
  // An unconstrained extra field is where a long string can appear without a schema change.
  topics(data)["character.identity"].data.extra = { note: { $parts: ["|H0:item:", "1|h|h"] } };
  const result = topics(normalize(data).export);
  expect(result["character.identity"].data.extra).toEqual({ note: "|H0:item:1|h|h" });
});

test("unknown topics are left out and reported", () => {
  const normalized = normalize(handBuilt());
  expect(normalized.skippedTopics).toEqual(["fixture.dropped", "fixture.long_text"]);
  expect(Object.keys(normalized.export.account?.topics ?? {})).toContain("account.currency");
});

test("the input is not changed", () => {
  const data = handBuilt();
  const before = structuredClone(data);
  normalize(data);
  expect(data).toStrictEqual(before);
});

test("a newer schema is named", () => {
  const data = handBuilt();
  data.meta.schema = 2;
  expect(() => normalize(data)).toThrow("schema 2; this tool reads schema 1");
});

test("an invalid export says where", () => {
  const data = handBuilt();
  topics(data)["character.identity"].data.raceId = "one";
  expect(() => normalize(data)).toThrow(/character\.identity\.data\.raceId: must be integer/);
});

test("a number that is not finite is refused", () => {
  const data = handBuilt();
  topics(data)["character.effects"].data.savedAt = Infinity;
  expect(() => normalize(data)).toThrow(ExportError);
});

test.each([
  ["os.execute('x')", "not a SavedVariables file"],
  ["Other = {}", "no ESOExporterData"],
])("a file that is not an export: %s", (content, message) => {
  expect(() => loadExport(content)).toThrow(message);
});

test("JSON output has sorted keys", () => {
  const text = toJson(normalize(handBuilt()).export);
  expect(Object.keys(JSON.parse(text))).toEqual(["account", "characters", "meta", "names"]);
  expect(text.endsWith("}\n")).toBe(true);
});
