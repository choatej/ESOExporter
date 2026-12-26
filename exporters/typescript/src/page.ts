/**
 * The browser page (page.html). It reads one SavedVariables file and sends nothing anywhere.
 * The build (scripts/build-page.mjs) inlines this and the page's style into one HTML file.
 *
 * Strings from the file may be another person's, so they only ever reach the page as text:
 * nothing here parses HTML.
 */

import { LANGUAGES, type Language } from "./esohub.ts";
import { toNodes, writeHtml, type Node as ViewNode } from "./html.ts";
import { ExportError, loadExport, type Normalized } from "./model.ts";
import { characterViews, type CharacterView } from "./view.ts";

function byId<T extends HTMLElement>(id: string): T {
  const found = document.getElementById(id);
  if (!found) throw new Error(`page.html has no element #${id}`);
  return found as T;
}

const picker = byId<HTMLInputElement>("file");
const redactSwitch = byId<HTMLInputElement>("redact");
const languageList = byId<HTMLSelectElement>("lang");
const status = byId("status");
const characters = byId("characters");

let loaded: Normalized | undefined;
/** Counts the files chosen, so that a slow read cannot replace a newer one. */
let latest = 0;

function element<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  text?: string,
): HTMLElementTagNameMap[K] {
  const made = document.createElement(tag);
  if (text !== undefined) made.textContent = text;
  return made;
}

function download(name: string, type: string, content: string): void {
  const url = URL.createObjectURL(new Blob([content], { type }));
  const anchor = element("a");
  anchor.href = url;
  anchor.download = name;
  anchor.click();
  // Not at once: some browsers read the blob only after the click has returned.
  setTimeout(() => URL.revokeObjectURL(url), 60_000);
}

function button(label: string, act: () => void): HTMLButtonElement {
  const made = element("button", label);
  made.type = "button";
  made.addEventListener("click", act);
  return made;
}

/** The element or text for a node of a view. */
function build(node: ViewNode): globalThis.Node {
  if (typeof node === "string") return document.createTextNode(node);
  const made = document.createElement(node.tag);
  for (const [name, value] of Object.entries(node.attributes)) made.setAttribute(name, value);
  made.append(...node.children.map(build));
  return made;
}

/** A button that copies `text`, and says for a moment whether it did. */
function copyButton(label: string, text: string): HTMLButtonElement {
  const made = button(label, () => {
    const say = (result: string) => {
      made.textContent = result;
      setTimeout(() => (made.textContent = label), 2000);
    };
    // A browser may offer no clipboard to a page opened from disk.
    Promise.resolve()
      .then(() => navigator.clipboard.writeText(text))
      .then(
        () => say("Copied"),
        () => say("Could not copy"),
      );
  });
  return made;
}

function section(view: CharacterView, at: number): HTMLElement {
  const made = element("section");
  const actions = element("p");
  actions.className = "actions";
  if (view.link) {
    const anchor = element("a", "Open in ESO-Hub");
    anchor.href = view.link.url;
    anchor.target = "_blank";
    anchor.rel = "noopener noreferrer";
    actions.append(anchor);
  }
  // The page's own style, so that a saved view looks as it does here.
  const style = () => document.querySelector("style")?.textContent ?? "";
  actions.append(
    button("Download JSON", () =>
      download(`${view.fileName}.json`, "application/json", view.json()),
    ),
    button("Download Markdown", () =>
      download(`${view.fileName}.md`, "text/markdown", view.markdown),
    ),
    copyButton("Copy Markdown", view.markdown),
    button("Download HTML", () =>
      download(`${view.fileName}.html`, "text/html", writeHtml(view.document, style())),
    ),
  );
  // The page's title is level 1, and ids must differ from one character to the next.
  const [title, ...rest] = toNodes(view.document, { shift: 1, prefix: `c${at + 1}-` }).map(build);
  made.append(title!, actions);
  if (!view.link) {
    made.append(element("p", "No ESO-Hub link: the export has no character identity."));
  } else if (view.link.missingTopics.length) {
    const missing = view.link.missingTopics.join(", ");
    made.append(element("p", `Parts of the ESO-Hub link are empty. Not exported: ${missing}.`));
  }
  made.append(...rest);
  return made;
}

function render(): void {
  characters.replaceChildren();
  if (!loaded) return;
  const views = characterViews(loaded.export, {
    redact: redactSwitch.checked,
    lang: languageList.value as Language,
  });
  characters.append(...views.map(section));
  if (!views.length) characters.append(element("p", "No characters in this export."));
}

async function open(name: string, read: () => Promise<Uint8Array>): Promise<void> {
  const chosen = ++latest;
  loaded = undefined;
  render();
  status.className = "";
  status.textContent = `Reading ${name}…`;
  try {
    const result = loadExport(await read());
    if (chosen !== latest) return;
    loaded = result;
    render();
    const skipped = result.skippedTopics.join(", ");
    status.textContent = skipped
      ? `Read ${name}. Left out unknown topics: ${skipped}.`
      : `Read ${name}.`;
  } catch (error) {
    if (chosen !== latest) return;
    loaded = undefined;
    characters.replaceChildren();
    status.className = "error";
    status.textContent =
      error instanceof ExportError
        ? `Could not read ${name}: ${error.message}`
        : `Could not read ${name}. ${String(error)}`;
  }
}

function openFile(file: File): void {
  void open(file.name, async () => new Uint8Array(await file.arrayBuffer()));
}

languageList.append(...LANGUAGES.map((lang) => new Option(lang, lang)));

picker.addEventListener("change", () => {
  const file = picker.files?.[0];
  if (file) openFile(file);
  // So that choosing the same file again, after a new save, reads it again.
  picker.value = "";
});
redactSwitch.addEventListener("change", render);
languageList.addEventListener("change", render);

// The whole page takes a drop; without this the browser would open the dropped file instead.
document.addEventListener("dragover", (event) => event.preventDefault());
document.addEventListener("drop", (event) => {
  event.preventDefault();
  const file = event.dataTransfer?.files[0];
  if (file) openFile(file);
});

// The slot a launcher fills. It is base64 so that no text in the file can end the element.
const preloaded = byId("preloaded").textContent?.trim();
if (preloaded) {
  void open("the export stored in this page", () =>
    Promise.resolve(Uint8Array.from(atob(preloaded), (char) => char.charCodeAt(0))),
  );
}
