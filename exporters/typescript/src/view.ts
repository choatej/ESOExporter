/** What the page shows for an export: one entry per character. No DOM here, so tests can run it. */

import { esohubLink, type Language, type Link } from "./esohub.ts";
import type { Export } from "./generated/models.ts";
import { compareText } from "./lists.ts";
import { gearTable, toMarkdown, type GearTable } from "./markdown.ts";
import { toJson } from "./model.ts";
import { namer } from "./names.ts";
import { redact } from "./redact.ts";

export interface Options {
  redact: boolean;
  lang: Language;
}

export interface CharacterView {
  name: string;
  /** A file name for this character's downloads, without the extension. */
  fileName: string;
  markdown: string;
  /** The Markdown cut at its gear table, so the page can draw that part as a real table. */
  parts: { before: string; gear: GearTable | undefined; after: string };
  /** Undefined when the export lacks the identity topic for this character. */
  link: Link | undefined;
  /** The JSON download, made only when asked for because it can be large. */
  json: () => string;
}

/** `name` with everything but letters, digits, `-` and `_` replaced, so any system accepts it. */
function fileName(name: string): string {
  const safe = name.replace(/[^\p{L}\p{M}\p{N}_-]+/gu, "-").replace(/^-+|-+$/g, "");
  return Array.from(safe).slice(0, 64).join("") || "character";
}

/**
 * `markdown` without the table's lines, which belong between `before` and `after`. No string from
 * the file can start a line with `#` or `|`, so the headings and rows found are our own.
 */
function split(markdown: string, gear: GearTable | undefined): CharacterView["parts"] {
  const heading = "\n### Gear\n";
  const at = markdown.indexOf(heading);
  if (!gear?.rows.length || at < 0) return { before: markdown, gear: undefined, after: "" };
  const start = at + heading.length;
  // A blank line, the headings, the rule under them, then one line for each row.
  const rest = markdown
    .slice(start)
    .split("\n")
    .slice(gear.rows.length + 3);
  return { before: markdown.slice(0, start), gear, after: rest.join("\n") };
}

/**
 * The characters of `data`, ordered as in the Markdown view. Each one's outputs are those of an
 * export holding only that character. Redaction is applied to the whole export first, so the
 * characters of one file keep different numbers.
 */
export function characterViews(data: Export, options: Options): CharacterView[] {
  const shown = options.redact ? redact(data) : data;
  const views = Object.entries(shown.characters ?? {})
    .sort(([idA, a], [idB, b]) => compareText(a.name, b.name) || compareText(idA, idB))
    .map(([id, character]) => {
      const only: Export = { ...shown, characters: { [id]: character } };
      const markdown = toMarkdown(only);
      const gear = gearTable(character.topics, namer(only));
      return {
        name: character.name,
        fileName: fileName(character.name),
        markdown,
        parts: split(markdown, gear),
        link: esohubLink(character.topics, options.lang),
        json: () => toJson(only),
      };
    });
  // A save of account topics only still has something to show and download.
  if (!views.length && Object.keys(shown.account?.topics ?? {}).length) {
    const markdown = toMarkdown(shown);
    views.push({
      name: "Account",
      fileName: "account",
      markdown,
      parts: split(markdown, undefined),
      link: undefined,
      json: () => toJson(shown),
    });
  }
  return views;
}
