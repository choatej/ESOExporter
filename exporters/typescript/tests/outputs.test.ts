/**
 * The output formats, against the expected files that the Python tests write; see
 * exporters/python/tests/test_outputs.py.
 */

import { readdirSync, readFileSync } from "node:fs";
import { basename, join } from "node:path";
import { describe, expect, test } from "vitest";
import { esohubLink, TOPICS } from "../src/esohub.ts";
import type { Topics } from "../src/generated/models.ts";
import { toMarkdown } from "../src/markdown.ts";
import { loadExport, type Export } from "../src/model.ts";
import { redact } from "../src/redact.ts";
import { exportValidator } from "../src/schema.ts";

const FIXTURES = join(import.meta.dirname, "../../../schema/fixtures");
const HAND_BUILT = join(FIXTURES, "hand-built/ESOExporterData.lua");
const REAL = readdirSync(join(FIXTURES, "real"))
  .filter((name) => name.endsWith(".lua"))
  .sort()
  .map((name) => join(FIXTURES, "real", name));
const SOURCES: [string, string][] = [
  ["hand-built", HAND_BUILT],
  ...REAL.map((path): [string, string] => [basename(path, ".lua"), path]),
];
const ONE = "4500000000000001";

const load = (path: string): Export => loadExport(readFileSync(path)).export;
const expected = (name: string) => readFileSync(join(FIXTURES, "expected", name), "utf8");
const handBuilt = () => load(HAND_BUILT);
const topicsOf = (data: Export, id = ONE): Topics => data.characters![id]!.topics;

describe("Markdown", () => {
  test.each(SOURCES)("%s", (name, path) => {
    expect(toMarkdown(load(path))).toBe(expected(`${name}.md`));
  });

  test("redacted", () => {
    expect(toMarkdown(redact(handBuilt()))).toBe(expected("hand-built.redacted.md"));
  });

  test("strings from the file are escaped", () => {
    const data = handBuilt();
    data.characters![ONE]!.name = "<img src=x>\n# *bold*";
    const worn = topicsOf(data)["character.equipment.worn"]!.data;
    (worn.items as { link: string }[])[0]!.link = "|H`x`\n# heading\n";
    const view = toMarkdown(data);
    expect(view).toContain(String.raw`## \<img src=x\> \# \*bold\*`);
    expect(view).toContain("```\n|H`x` # heading\n```");
  });

  test("characters are ordered by name, by code point", () => {
    const data = handBuilt();
    // U+FF21 sorts before U+1F600 by code point, and after it by UTF-16 unit.
    data.characters![ONE]!.name = "\u{1f600}";
    data.characters!["4500000000000002"]!.name = "\uff21";
    const view = toMarkdown(data);
    expect(view.indexOf("## \uff21")).toBeLessThan(view.indexOf("## \u{1f600}"));
  });

  test("an export with no characters", () => {
    expect(toMarkdown({ meta: handBuilt().meta })).toContain("No characters in this export.");
  });
});

describe("ESO-Hub links", () => {
  test("the hand-built fixture", () => {
    const links = Object.entries(handBuilt().characters!)
      .sort()
      .flatMap(([, character]) => esohubLink(character.topics) ?? []);
    expect(links.map((link) => `${link.url}\n`).join("")).toBe(expected("esohub.txt"));
  });

  test("every real topic on one character", () => {
    const topics: Topics = Object.assign(
      {},
      ...REAL.flatMap((path) => Object.values(load(path).characters ?? {}).map((c) => c.topics)),
    );
    const link = esohubLink(topics)!;
    expect(link.missingTopics).toEqual([]);
    expect(`${link.url}\n`).toBe(expected("esohub-real.txt"));
  });

  test("without the optional topics", () => {
    const identity = handBuilt().characters![ONE]!.topics["character.identity"]!;
    identity.data = { ...identity.data, classId: 6, raceId: 3, lfgRole: 0 };
    const link = esohubLink({ "character.identity": identity }, "de")!;
    expect(link.url).toBe(
      "https://eso-hub.com/de/build-editor?addondata=6;3;;;0" + "%3B".repeat(11),
    );
    expect(link.missingTopics).toEqual(TOPICS.slice(1));
    expect(esohubLink({})).toBeUndefined();
  });

  test("sends the skill lines' ability for a bar slot", () => {
    const topics = topicsOf(handBuilt());
    const slot = { index: 3, type: 1, id: 39073, abilityId: 39073, progressionIndex: 28 };
    const ability = { abilityId: 39052, progressionIndex: 28, passive: false };
    const bars = topics["character.skills.bars"]!;
    bars.data = { bars: [{ category: 1, slots: [slot] }] };
    const lines = topics["character.skills.lines"]!;
    lines.data = { lines: [{ type: 2, abilities: [ability] }] } as unknown as typeof lines.data;
    const link = esohubLink(topics)!;
    expect(decodeURIComponent(link.url).split(";")[8]).toBe("39052,0,0,0,0,0");
  });

  test("leaves poisons out", () => {
    const topics = topicsOf(handBuilt());
    const worn = topics["character.equipment.worn"]!;
    const items = [
      { slot: 13, link: "|H0:item:76827:36:50:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:6|h|h" },
      { slot: 14, link: "|H0:item:79690:6:1:0:0:0:0:0:0:0:0:0:0:0:0:36:0:0:0:0:0|h|h" },
    ];
    worn.data = { items } as unknown as typeof worn.data;
    const link = esohubLink(topics)!;
    expect(decodeURIComponent(link.url).split(";")[12]).toBe("");
  });

  test.each([
    [undefined, "2"],
    [0, "0"],
    [1, "1"],
  ])("prefers the game's curse type (%s) over the effects", (curseType, expected) => {
    const topics = {
      "character.identity": { data: { raceId: 3, classId: 6, curseType } },
      "character.effects": { data: { effects: [{ abilityId: 35658 }] } },
    } as unknown as Topics;
    expect(decodeURIComponent(esohubLink(topics)!.url).split(";")[4]).toBe(expected);
  });
});

describe("redaction", () => {
  test("replaces names, ids and the server", () => {
    const data = handBuilt();
    const result = redact(data);
    expect(Object.keys(result.characters!)).toEqual(["1", "2"]);
    expect(result.characters!["1"]!.name).toBe("Character 1");
    expect(result.characters!["1"]!.topics).toStrictEqual(topicsOf(data));
    expect(result.meta).not.toHaveProperty("server");
    expect(JSON.stringify(result)).not.toContain(ONE);
    expect(JSON.stringify(result)).not.toContain("Test Character");
    expect(exportValidator()(result)).toBe(true);
  });

  test("does not change its input", () => {
    const data = handBuilt();
    const before = structuredClone(data);
    redact(data);
    expect(data).toStrictEqual(before);
  });
});
