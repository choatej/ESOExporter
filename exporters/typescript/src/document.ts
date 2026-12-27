/**
 * A view as a list of blocks, and its Markdown writer (html.ts is the other writer). Every string in
 * a view is plain text; a writer escapes it for its own format, so nothing from a file is markup.
 */

/** A piece of inline text: plain, or marked. */
export type Span =
  string | { strong: string } | { sub: string } | { br: true } | { quality: number; text: string };

export type Text = Span | Span[];

export type Block =
  | { kind: "heading"; level: number; text: string }
  | { kind: "paragraph"; lines: Text[] }
  | { kind: "table"; headings: string[]; rows: Text[][]; right: readonly number[] }
  | { kind: "code"; value: string }
  | { kind: "details"; summary: string; blocks: Block[] }
  /** The link back to the list of contents. */
  | { kind: "back" };

export interface ViewDocument {
  title: string;
  /** What comes before the list of contents. */
  intro: Block[];
  /** Its level 2 headings are the list of contents. */
  body: Block[];
}

export const paragraph = (...lines: Text[]): Block => ({ kind: "paragraph", lines });

/** A table; the columns in `right` align right. */
export const table = (
  headings: string[],
  rows: Text[][],
  right: readonly number[] = [],
): Block => ({
  kind: "table",
  headings,
  rows,
  right,
});

/** The blocks that there are. */
export const join = (blocks: (Block | undefined)[]): Block[] =>
  blocks.filter((block) => block !== undefined);

/** The anchor GitHub gives each heading of the list of contents. */
export function anchors(headings: string[]): string[] {
  const seen = new Map([["contents", 1]]);
  return headings.map((heading) => {
    const slug = heading
      .toLowerCase()
      .replace(/[^\p{L}\p{M}\p{N} _-]+/gu, "")
      .replaceAll(" ", "-");
    const times = seen.get(slug) ?? 0;
    seen.set(slug, times + 1);
    return times ? `${slug}-${times}` : slug;
  });
}

/** The headings in the list of contents. */
export const listed = (view: ViewDocument): string[] =>
  view.body.flatMap((block) => (block.kind === "heading" && block.level === 2 ? [block.text] : []));

// --- Markdown ---------------------------------------------------------------------------------

const SPECIAL = /[\\`*_[\]<>#|~&]/g;

const escape = (value: string) => value.replace(SPECIAL, "\\$&");

function span(part: Span): string {
  if (typeof part === "string") return escape(part);
  if ("strong" in part) return `**${escape(part.strong)}**`;
  if ("sub" in part) return `<sub>${escape(part.sub)}</sub>`;
  if ("br" in part) return "<br>";
  return escape(part.text);
}

const inline = (value: Text): string => [value].flat().map(span).join("");

/** `value` in a code block, fenced with more backticks than it contains. */
function fenced(value: string): string {
  const longest = Math.max(0, ...(value.match(/`+/g) ?? []).map((run) => run.length));
  const fence = "`".repeat(Math.max(3, longest + 1));
  return `${fence}\n${value}\n${fence}`;
}

function markdown(block: Block): string {
  switch (block.kind) {
    case "heading":
      return `${"#".repeat(block.level)} ${escape(block.text)}`;
    case "paragraph":
      return block.lines.map(inline).join("  \n");
    case "table":
      return [
        `| ${block.headings.map(escape).join(" | ")} |`,
        `|${block.headings.map((_, at) => (block.right.includes(at) ? " ---: |" : " --- |")).join("")}`,
        ...block.rows.map((row) => `| ${row.map(inline).join(" | ")} |`),
      ].join("\n");
    case "code":
      return fenced(block.value);
    case "details":
      return [
        `<details>\n<summary>${escape(block.summary)}</summary>`,
        ...block.blocks.map(markdown),
        "</details>",
      ].join("\n\n");
    case "back":
      return "[↑ Contents](#contents)";
  }
}

/** The document as Markdown, ending with a newline. */
export function writeMarkdown(view: ViewDocument): string {
  const headings = listed(view);
  const links = anchors(headings);
  const contents = headings.length
    ? ["## Contents", headings.map((text, at) => `- [${escape(text)}](#${links[at]})`).join("\n")]
    : [];
  const blocks = [
    `# ${escape(view.title)}`,
    ...view.intro.map(markdown),
    ...contents,
    ...view.body.map(markdown),
  ];
  return `${blocks.join("\n\n")}\n`;
}
