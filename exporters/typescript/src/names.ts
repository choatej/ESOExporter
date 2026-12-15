/**
 * What the export's `names` tables call an id (docs/ARCHITECTURE.md 4.4). It follows
 * exporters/python's `names.py`.
 */

import type { Export } from "./generated/models.ts";

// The game's grammar suffix, such as "^F" or "^p", which it strips before showing a name.
const SUFFIX = /\^[A-Za-z]+/g;

export type Name = (kind: string, id: unknown) => string | undefined;

/** A lookup of (kind, id): the name to show, or undefined when the export has none. */
export function namer(data: Export): Name {
  const kinds = (data.names?.kinds ?? {}) as Record<string, Record<string, string>>;
  return (kind, id) => {
    const key = String(id);
    // Keys come from a file, so only the table's own count.
    const table = Object.hasOwn(kinds, kind) ? kinds[kind]! : {};
    const found = Object.hasOwn(table, key) ? table[key]! : "";
    return found.replace(SUFFIX, "") || undefined;
  };
}
