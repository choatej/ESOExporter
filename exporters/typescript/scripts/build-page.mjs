#!/usr/bin/env node
// @ts-check
/**
 * Build the default post-processor as one self-contained file, dist/esoexporter.html: the
 * bundled script and the style are inline, and a Content-Security-Policy allows exactly those
 * two by hash and nothing from anywhere else (images only as data: URLs,
 * for the tab icon). The icon is assets/icon.svg, inlined. The page shows the version in package.json.
 *
 *     node scripts/build-page.mjs
 */

import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { build } from "esbuild";

const PROJECT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const OUT_DIR = join(PROJECT, "dist");

/** @param {string} content */
const hash = (content) => `'sha256-${createHash("sha256").update(content).digest("base64")}'`;

/**
 * @param {string} text
 * @param {string} marker
 * @param {string} replacement
 */
function replaceOnce(text, marker, replacement) {
  const parts = text.split(marker);
  if (parts.length !== 2) throw new Error(`page.html must hold ${marker} exactly once`);
  // Not String.replace, which reads `$` patterns in the replacement.
  return parts.join(replacement);
}

// The browser turns CRLF into LF before it hashes, so hash what it will see.
const template = readFileSync(join(PROJECT, "src", "page.html"), "utf8").replaceAll("\r\n", "\n");
const style = /<style>([\s\S]*?)<\/style>/.exec(template)?.[1];
if (style === undefined) throw new Error("page.html has no <style> element");

const bundle = await build({
  absWorkingDir: PROJECT,
  entryPoints: ["src/page.ts"],
  bundle: true,
  platform: "browser",
  format: "iife",
  target: "es2022",
  write: false,
});
const script = `\n${bundle.outputFiles[0]?.text ?? ""}`.replaceAll("\r\n", "\n");
// Either would change where the browser thinks the inline script ends.
if (/<\/script|<!--/i.test(script)) throw new Error("the bundle cannot be inlined in a page");

const { version } = JSON.parse(readFileSync(join(PROJECT, "package.json"), "utf8"));

// One source for the header image and the tab icon. The header copy is decoration beside the name.
const icon = readFileSync(join(PROJECT, "..", "..", "assets", "icon.svg"), "utf8").trim();
const favicon = `data:image/svg+xml;base64,${Buffer.from(icon).toString("base64")}`;

// Nothing is allowed unless listed, so the page cannot fetch, post or load anything.
const policy = [
  "default-src 'none'",
  `script-src ${hash(script)}`,
  `style-src ${hash(style)}`,
  // A data: URL carries its own bytes, so this loads nothing from anywhere.
  "img-src data:",
  "base-uri 'none'",
  "form-action 'none'",
].join("; ");

let page = replaceOnce(
  template,
  "<!-- content-security-policy -->",
  `<meta http-equiv="Content-Security-Policy" content="${policy}" />`,
);
page = replaceOnce(page, "<!-- favicon -->", `<link rel="icon" href="${favicon}" />`);
page = replaceOnce(page, "<!-- logo -->", icon.replace("<svg ", '<svg aria-hidden="true" '));
page = replaceOnce(page, "<!-- version -->", `ESOExporter viewer ${version}`);
page = replaceOnce(page, "<script></script>", `<script>${script}</script>`);

// So that nothing from an earlier build is taken for part of this one.
rmSync(OUT_DIR, { recursive: true, force: true });
mkdirSync(OUT_DIR, { recursive: true });
writeFileSync(join(OUT_DIR, "esoexporter.html"), page);
console.log(`wrote dist/esoexporter.html (${(Buffer.byteLength(page) / 1024).toFixed(0)} KiB)`);
