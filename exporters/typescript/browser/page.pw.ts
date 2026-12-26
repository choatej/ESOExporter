/**
 * The built single file, in a headless browser, opened from disk as a user opens it. Its
 * downloads must say what the Python tool says (schema/fixtures/expected/).
 */

import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { expect, test, type Page } from "@playwright/test";

const BUILT = join(import.meta.dirname, "../dist/esoexporter.html");
const FIXTURES = join(import.meta.dirname, "../../../schema/fixtures");
const HAND_BUILT = join(FIXTURES, "hand-built/ESOExporterData.lua");

const fixtures = [
  { name: "hand-built", path: HAND_BUILT },
  ...readdirSync(join(FIXTURES, "real"))
    .filter((file) => file.endsWith(".lua"))
    .sort()
    .map((file) => ({ name: file.slice(0, -4), path: join(FIXTURES, "real", file) })),
];

const expected = (file: string): string => readFileSync(join(FIXTURES, "expected", file), "utf8");

/** Problems and requests seen while the page ran; every test expects none. */
let problems: string[];

test.beforeEach(async ({ page, context }) => {
  problems = [];
  page.on("pageerror", (error) => problems.push(`error: ${error.message}`));
  page.on("console", (message) => {
    if (message.type() === "error") problems.push(`console: ${message.text()}`);
  });
  await context.route(/^(?!file:|blob:)/, (route) => {
    problems.push(`request: ${route.request().url()}`);
    return route.abort();
  });
});

async function show(page: Page, path: string, file = BUILT): Promise<void> {
  await page.goto(pathToFileURL(file).href);
  await page.setInputFiles("#file", path);
  await expect(page.locator("#status")).toContainText("Read ");
  await expect(page.locator("#status")).not.toContainText("Reading");
}

/** The text of every section's download of one kind, in page order. */
async function downloads(page: Page, label: string): Promise<string[]> {
  const texts: string[] = [];
  for (const button of await page.getByRole("button", { name: label }).all()) {
    const [download] = await Promise.all([page.waitForEvent("download"), button.click()]);
    texts.push(readFileSync(await download.path(), "utf8"));
  }
  return texts;
}

/** The per-character JSON downloads put back together. */
async function downloadedExport(page: Page): Promise<unknown> {
  const parts = (await downloads(page, "Download JSON")).map((text) => JSON.parse(text));
  expect(parts.length).toBeGreaterThan(0);
  return {
    ...parts[0],
    characters: Object.assign({}, ...parts.map((part) => part.characters)),
  };
}

for (const fixture of fixtures) {
  test(`${fixture.name}: the JSON download matches the expected export`, async ({ page }) => {
    await show(page, fixture.path);
    expect(await downloadedExport(page)).toEqual(JSON.parse(expected(`${fixture.name}.json`)));
    expect(problems).toEqual([]);
  });
}

// One character each, so that a download is the whole expected file.
for (const fixture of fixtures.slice(1)) {
  test(`${fixture.name}: the Markdown download matches the expected view`, async ({ page }) => {
    await show(page, fixture.path);
    expect(await downloads(page, "Download Markdown")).toEqual([expected(`${fixture.name}.md`)]);
    expect(problems).toEqual([]);
  });
}

test("ESO-Hub links and redaction match the Python tool", async ({ page }) => {
  await show(page, HAND_BUILT);
  const links = await page
    .getByRole("link", { name: "Open in ESO-Hub" })
    .evaluateAll((anchors) => anchors.map((anchor) => anchor.getAttribute("href")));
  expect(links).toEqual(expected("esohub.txt").trim().split("\n"));

  await page.check("#redact");
  await expect(page.getByRole("heading", { level: 2 }).first()).toHaveText("Character 1");
  const redacted = await downloads(page, "Download Markdown");
  // Each download is one character; each must be a part of the whole redacted view.
  const whole = expected("hand-built.redacted.md");
  for (const text of redacted) {
    // The account section comes with every download; the character is the last section.
    expect(whole).toContain("## Account");
    expect(whole).toContain(text.slice(text.lastIndexOf("\n## ")).trim());
  }
  expect(problems).toEqual([]);
});

test("the view is shown as headings, tables and sections that close", async ({ page }) => {
  await show(page, HAND_BUILT);
  const section = page.locator("section").first();
  await expect(section.getByRole("heading", { level: 3, name: "Gear" })).toBeVisible();
  await expect(section.locator("th").first()).toHaveText("Level");
  const slot = section.getByRole("cell", { name: "Head", exact: true });
  await expect(slot).toBeVisible();
  await section.getByRole("heading", { name: "Gear" }).click();
  await expect(slot).toBeHidden();
  await section.getByRole("link", { name: "Gear" }).click();
  expect(page.url()).toMatch(/#c1-gear$/);
  expect(problems).toEqual([]);
});

test("Copy Markdown puts the download's text on the clipboard", async ({ page, context }) => {
  await context.grantPermissions(["clipboard-read", "clipboard-write"]);
  await show(page, HAND_BUILT);
  const [markdown] = await downloads(page, "Download Markdown");
  await page.getByRole("button", { name: "Copy Markdown" }).first().click();
  await expect(page.getByRole("button", { name: "Copied" })).toBeVisible();
  expect(await page.evaluate(() => navigator.clipboard.readText())).toBe(markdown);
  expect(problems).toEqual([]);
});

test("the HTML download opens by itself, styled and loading nothing", async ({
  page,
}, testInfo) => {
  await show(page, HAND_BUILT);
  const [html] = await downloads(page, "Download HTML");
  const file = testInfo.outputPath("view.html");
  writeFileSync(file, html!);

  await page.goto(pathToFileURL(file).href);
  await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
  await expect(page.getByRole("heading", { level: 2, name: "Gear" })).toBeVisible();
  await expect(page.locator("script")).toHaveCount(0);
  // The style applies, so the policy of the file allows it.
  await expect(page.locator("th").first()).toHaveCSS("border-top-style", "solid");
  expect(problems).toEqual([]);
});

test("the page shows its version", async ({ page }) => {
  const project = join(import.meta.dirname, "../package.json");
  const { version } = JSON.parse(readFileSync(project, "utf8")) as { version: string };
  await page.goto(pathToFileURL(BUILT).href);
  await expect(page.locator("footer")).toHaveText(`ESOExporter viewer ${version}`);
  expect(problems).toEqual([]);
});

test("the page shows the icon, in the heading and as the tab icon", async ({ page }) => {
  await page.goto(pathToFileURL(BUILT).href);
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("ESOExporter");
  await expect(page.locator("h1 svg")).toBeVisible();
  const loads = await page.locator('link[rel="icon"]').evaluate(async (link: HTMLLinkElement) => {
    const image = new Image();
    image.src = link.href;
    await image.decode();
    return image.naturalWidth > 0;
  });
  expect(loads).toBe(true);
  expect(problems).toEqual([]);
});

test("a file dropped on the page is read", async ({ page }) => {
  await page.goto(pathToFileURL(BUILT).href);
  await page.evaluate(
    (text) => {
      const transfer = new DataTransfer();
      transfer.items.add(new File([text], "dropped.lua"));
      document.body.dispatchEvent(
        new DragEvent("drop", { dataTransfer: transfer, bubbles: true, cancelable: true }),
      );
    },
    readFileSync(HAND_BUILT, "utf8"),
  );
  await expect(page.locator("#status")).toContainText("Read dropped.lua.");
  expect(problems).toEqual([]);
});

test("data put in the page's slot is shown on opening", async ({ page }, testInfo) => {
  const slot = '<script type="text/plain" id="preloaded">';
  const built = readFileSync(BUILT, "utf8");
  expect(built.split(`${slot}</script>`)).toHaveLength(2);
  const data = readFileSync(HAND_BUILT).toString("base64");
  const file = testInfo.outputPath("loaded.html");
  writeFileSync(
    file,
    built.replace(`${slot}</script>`, () => `${slot}${data}</script>`),
  );

  await page.goto(pathToFileURL(file).href);
  await expect(page.locator("#status")).toContainText("Read the export stored in this page.");
  expect(await downloadedExport(page)).toEqual(JSON.parse(expected("hand-built.json")));
  expect(problems).toEqual([]);
});

test("the page's policy stops requests and eval", async ({ page }) => {
  await page.goto(pathToFileURL(BUILT).href);
  const blocked = await page.evaluate(async () => {
    const seen = new Set<string>();
    document.addEventListener("securitypolicyviolation", (event) => {
      seen.add(event.effectiveDirective);
    });
    await fetch("https://example.invalid/fetch").catch(() => undefined);
    navigator.sendBeacon("https://example.invalid/beacon", "data");
    new Image().src = "https://example.invalid/image.png";
    const script = document.createElement("script");
    script.textContent = "window.injected = true";
    document.body.append(script);
    await new Promise((done) => setTimeout(done, 500));
    return { directives: [...seen].sort(), injected: "injected" in window };
  });
  expect(blocked).toEqual({
    directives: ["connect-src", "img-src", "script-src-elem"],
    injected: false,
  });
  expect(problems.filter((problem) => problem.startsWith("request:"))).toEqual([]);
});
