/** The browser tests run against the built file, so build first (`npm run check` does). */

import { defineConfig, devices } from "@playwright/test";

export default defineConfig({
  testDir: "browser",
  // Not *.spec.ts, which Vitest would pick up.
  testMatch: "**/*.pw.ts",
  forbidOnly: !!process.env["CI"],
  reporter: "list",
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
});
