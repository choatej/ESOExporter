import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";
import { toNodes, writeHtml, type Node } from "../src/html.ts";
import { toDocument } from "../src/markdown.ts";
import { loadExport, type Export } from "../src/model.ts";

const FIXTURES = join(import.meta.dirname, "../../../schema/fixtures");
const handBuilt = (): Export =>
  loadExport(readFileSync(join(FIXTURES, "hand-built/ESOExporterData.lua"))).export;
const ONE = "4500000000000001";

const elements = (nodes: Node[]): Exclude<Node, string>[] =>
  nodes.flatMap((each) => (typeof each === "string" ? [] : [each, ...elements(each.children)]));

describe("the HTML view", () => {
  test("strings from the file are never markup", () => {
    const data = handBuilt();
    data.characters![ONE]!.name = '<img src=x onerror="alert(1)"> & </title><script>';
    const worn = data.characters![ONE]!.topics["character.equipment.worn"]!.data;
    (worn.items as { link: string }[])[0]!.link = "</code></pre><script>alert(2)</script>";
    const html = writeHtml(toDocument(data), "");
    expect(html).not.toContain("<img");
    expect(html).not.toContain("<script");
    expect(html).toContain("&lt;img src=x onerror=&quot;alert(1)&quot;&gt; &amp; &lt;/title&gt;");
    expect(html).toContain("&lt;/code&gt;&lt;/pre&gt;&lt;script&gt;");
  });

  test("every link in the view leads to an id in it", () => {
    const all = elements(toNodes(toDocument(handBuilt()), { shift: 1, prefix: "c2-" }));
    const ids = all.flatMap((each) => each.attributes["id"] ?? []);
    const links = all.flatMap((each) => each.attributes["href"] ?? []);
    expect(links.length).toBeGreaterThan(0);
    expect(new Set(ids).size).toBe(ids.length);
    expect(ids.every((id) => id.startsWith("c2-"))).toBe(true);
    for (const link of links) expect(ids).toContain(link.slice(1));
  });

  test("an item's quality fills its name and quality cells", () => {
    const data = handBuilt();
    const worn = data.characters![ONE]!.topics["character.equipment.worn"]!.data;
    (worn.items as { displayQuality?: number }[])[0]!.displayQuality = 4;
    const all = elements(toNodes(toDocument(data)));
    const quality = all.filter((each) => each.attributes["class"] === "quality-4");
    expect(quality.map((each) => each.tag)).toEqual(["td", "td"]);
    expect(quality.map((each) => each.children)).toEqual([["test item"], ["quality 4"]]);
  });

  test("the file holds the style given", () => {
    const html = writeHtml(toDocument(handBuilt()), "body { margin: 0 }");
    expect(html.startsWith("<!doctype html>\n")).toBe(true);
    expect(html).toContain("<style>body { margin: 0 }</style>");
  });
});
