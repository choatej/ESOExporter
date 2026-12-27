/** What the page shows for an export: one entry per character. No DOM here, so tests can run it. */

import { writeMarkdown, type ViewDocument } from "./document.ts";
import { esohubLink, type Language, type Link } from "./esohub.ts";
import type { Export } from "./generated/models.ts";
import { compareText } from "./lists.ts";
import { toDocument } from "./markdown.ts";
import { toJson } from "./model.ts";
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
  /** What the page draws and saves as HTML; `markdown` is the same view written out. */
  document: ViewDocument;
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
      const document = toDocument(only);
      return {
        name: character.name,
        fileName: fileName(character.name),
        markdown: writeMarkdown(document),
        document,
        link: esohubLink(character.topics, options.lang),
        json: () => toJson(only),
      };
    });
  // A save of account topics only still has something to show and download.
  if (!views.length && Object.keys(shown.account?.topics ?? {}).length) {
    const document = toDocument(shown);
    views.push({
      name: "Account",
      fileName: "account",
      markdown: writeMarkdown(document),
      document,
      link: undefined,
      json: () => toJson(shown),
    });
  }
  return views;
}
