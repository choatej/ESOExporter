/**
 * The HTML writer of a view (document.ts writes the Markdown). It makes a tree of nodes, not
 * markup: the page builds elements from the tree and `writeHtml` escapes it into a file, so a
 * string from a SavedVariables file is only ever text. No DOM here, so tests can run it.
 */

import {
  anchors,
  listed,
  type Block,
  type Span,
  type Text,
  type ViewDocument,
} from "./document.ts";

export interface Element {
  tag: string;
  attributes: Record<string, string>;
  children: Node[];
}

export type Node = string | Element;

export interface Placement {
  /** Added to every heading level, for a view inside a page that has headings of its own. */
  shift?: number;
  /** Begins every id, so that two views in one page keep their links apart. */
  prefix?: string;
}

function node(
  tag: string,
  children: Node[] = [],
  attributes: Record<string, string> = {},
): Element {
  return { tag, attributes, children };
}

function span(part: Span): Node {
  if (typeof part === "string") return part;
  if ("strong" in part) return node("strong", [part.strong]);
  if ("sub" in part) return node("small", [part.sub]);
  if ("br" in part) return node("br");
  return node("span", [part.text], { class: qualityClass(part.quality) });
}

const inline = (value: Text): Node[] => [value].flat().map(span);

const qualityClass = (quality: number) => `quality-${String(Math.trunc(quality))}`;

/** A table cell. One of an item's quality is filled with that color, whole. */
function cell(tag: "th" | "td", value: Text, right: boolean): Element {
  if (typeof value === "object" && "quality" in value) {
    // The quality is written too; the color only repeats it.
    return node(tag, [value.text], { class: qualityClass(value.quality) });
  }
  return node(tag, inline(value), right ? { class: "right" } : {});
}

function table({ headings, rows, right }: Block & { kind: "table" }): Node {
  const line = (cells: Text[], tag: "th" | "td") =>
    node(
      "tr",
      cells.map((value, at) => cell(tag, value, right.includes(at))),
    );
  const body = node(
    "tbody",
    rows.map((cells) => line(cells, "td")),
  );
  // A wide table scrolls by itself, not the whole page.
  return node("div", [node("table", [node("thead", [line(headings, "th")]), body])], {
    class: "scroll",
  });
}

/** Any block but a heading or a link back, which `writeBody` places. */
function plain(block: Block): Node {
  switch (block.kind) {
    case "paragraph":
      return node(
        "p",
        block.lines.flatMap((line, at) => [...(at ? [node("br")] : []), ...inline(line)]),
      );
    case "table":
      return table(block);
    case "code":
      return node("pre", [node("code", [block.value])]);
    case "details":
      return node("details", [node("summary", [block.summary]), ...block.blocks.map(plain)]);
    default:
      throw new Error(`a ${block.kind} cannot be inside details`);
  }
}

/**
 * The title, the list of contents and the body of `view`. Its level 2 and 3 headings begin sections
 * that a reader can close; all start open.
 */
export function toNodes(view: ViewDocument, { shift = 0, prefix = "" }: Placement = {}): Node[] {
  const heading = (level: number, text: string, id?: string) =>
    node(`h${String(level + shift)}`, [text], id === undefined ? {} : { id: prefix + id });
  const ids = anchors(listed(view));
  const contents = ids.length
    ? [
        heading(2, "Contents", "contents"),
        node(
          "ul",
          listed(view).map((text, at) =>
            node("li", [node("a", [text], { href: `#${prefix}${ids[at]!}` })]),
          ),
        ),
      ]
    : [];

  const made: Node[] = [heading(1, view.title), ...view.intro.map(plain), ...contents];
  /** The sections being filled, outermost first. */
  const open: { level: number; element: Element }[] = [];
  const add = (child: Node) => (open.at(-1)?.element.children ?? made).push(child);
  const close = (level: number) => {
    while (open.length && open.at(-1)!.level >= level) open.pop();
  };
  let listedAt = 0;
  for (const block of view.body) {
    if (block.kind === "back") {
      close(3);
      add(node("p", [node("a", ["↑ Contents"], { href: `#${prefix}contents` })]));
    } else if (block.kind !== "heading") {
      add(plain(block));
    } else {
      close(block.level);
      const id = block.level === 2 ? ids[listedAt++] : undefined;
      const title = heading(block.level, block.text, id);
      if (block.level > 3) {
        add(title);
      } else {
        const element = node("details", [node("summary", [title])], { open: "" });
        add(element);
        open.push({ level: block.level, element });
      }
    }
  }
  return made;
}

const ENTITIES: Record<string, string> = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" };
const escape = (value: string) => value.replace(/[&<>"]/g, (char) => ENTITIES[char]!);

function markup(each: Node): string {
  if (typeof each === "string") return escape(each);
  const attributes = Object.entries(each.attributes)
    .map(([name, value]) => ` ${name}="${escape(value)}"`)
    .join("");
  const start = `<${each.tag}${attributes}>`;
  if (each.tag === "br") return start;
  // A line break right after <pre> is dropped by the browser, so none is added anywhere.
  return `${start}${each.children.map(markup).join("")}</${each.tag}>`;
}

/**
 * `view` as one HTML file that needs nothing else: `style` is put inside it, and its policy lets it
 * run no script and load nothing.
 */
export function writeHtml(view: ViewDocument, style: string): string {
  return [
    "<!doctype html>",
    '<html lang="en">',
    "<head>",
    '<meta charset="utf-8">',
    `<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">`,
    '<meta name="viewport" content="width=device-width, initial-scale=1">',
    `<title>${escape(view.title)}</title>`,
    `<style>${style}</style>`,
    "</head>",
    "<body>",
    ...toNodes(view).map(markup),
    "</body>",
    "</html>",
    "",
  ].join("\n");
}
