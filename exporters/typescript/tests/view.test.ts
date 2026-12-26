import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";
import { loadExport, type Export } from "../src/model.ts";
import { characterViews } from "../src/view.ts";

const FIXTURES = join(import.meta.dirname, "../../../schema/fixtures");
const expected = (name: string) => readFileSync(join(FIXTURES, "expected", name), "utf8");
const handBuilt = (): Export =>
  loadExport(readFileSync(join(FIXTURES, "hand-built/ESOExporterData.lua"))).export;
const ONE = "4500000000000001";
const PLAIN = { redact: false, lang: "en" } as const;

describe("character views", () => {
  test("each character has only its own outputs", () => {
    const data = handBuilt();
    const views = characterViews(data, PLAIN);
    expect(views).toHaveLength(2);
    for (const view of views) {
      const only = JSON.parse(view.json()) as Export;
      const names = Object.values(only.characters!).map((character) => character.name);
      expect(names).toEqual([view.name]);
      expect(view.markdown.startsWith(`# ${view.name}\n`)).toBe(true);
      expect(only.meta).toEqual(data.meta);
    }
  });

  test("the gear table is cut out of the Markdown for the page", () => {
    const [view] = characterViews(handBuilt(), PLAIN);
    const { before, gear, after } = view!.parts;
    expect(before).toContain("\n## Gear\n");
    expect(gear!.headings.at(-1)).toBe("Link");
    expect(gear!.rows.map((row) => row.at(-1)!.slice(0, 4))).toEqual(["|H0:", "|H0:"]);
    expect(after).toContain("\n## Skill bars\n");
    expect(after).toContain("\n## Appendix: raw data\n");
    expect(before).not.toContain("|H0:");
    expect(before).not.toContain("| Slot |");
  });

  test("characters are ordered by name", () => {
    const data = handBuilt();
    data.characters![ONE]!.name = "Zed";
    data.characters!["4500000000000002"]!.name = "Abe";
    expect(characterViews(data, PLAIN).map((view) => view.name)).toEqual(["Abe", "Zed"]);
  });

  test("the link follows the language", () => {
    const urls = characterViews(handBuilt(), { redact: false, lang: "de" }).flatMap(
      (view) => view.link?.url ?? [],
    );
    const english = expected("esohub.txt").trimEnd().split("\n");
    expect(urls.sort()).toEqual(english.map((url) => url.replace("/en/", "/de/")).sort());
  });

  test("redaction reaches every output and keeps the characters apart", () => {
    const views = characterViews(handBuilt(), { redact: true, lang: "en" });
    expect(views.map((view) => view.name)).toEqual(["Character 1", "Character 2"]);
    expect(views.map((view) => view.fileName)).toEqual(["Character-1", "Character-2"]);
    const everything = views.map((view) => view.markdown + view.json()).join("");
    expect(everything).not.toContain("Test Character");
    expect(everything).not.toContain(ONE);
  });

  test.each([
    ["Sir Kay the Bold", "Sir-Kay-the-Bold"],
    ["D'ren/..\\Ilur", "D-ren-Ilur"],
    ["Élodie", "Élodie"],
    ["../", "character"],
  ])("the file name for %s", (name, fileName) => {
    const data = handBuilt();
    data.characters![ONE]!.name = name;
    const view = characterViews(data, PLAIN).find((each) => each.name === name)!;
    expect(view.fileName).toBe(fileName);
  });

  test("an export with no characters", () => {
    expect(characterViews({ meta: handBuilt().meta }, PLAIN)).toEqual([]);
  });

  test("an export with only account topics is shown as the account", () => {
    const data = handBuilt();
    delete data.characters;
    const views = characterViews(data, PLAIN);
    expect(views.map((view) => view.name)).toEqual(["Account"]);
    expect(views[0]!.markdown).toContain("## Account");
  });
});

test("redaction removes guild names and nicknames", () => {
  const [view] = characterViews(handBuilt(), { redact: true, lang: "en" });
  const json = view!.json();
  expect(json).toContain('"Guild 1"');
  expect(json).not.toContain("Test Guild One");
  expect(json).not.toContain("nickname");
});
