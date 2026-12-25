/**
 * Turn a SavedVariables export into the normalized model every post-processor shares
 * (docs/ARCHITECTURE.md 3.4). It follows exporters/python's `model.py`.
 *
 * The normalized model keeps the layout of the storage envelope, so the generated `Export` type
 * describes it, and the game's raw ids: names are not resolved. It differs from the stored form in
 * three ways, all of which undo what SavedVariables does to the data:
 *
 * - `$parts` tables are joined back into one string;
 * - an empty table becomes `[]` where the schema says it is a list;
 * - topics without a schema (from a newer add-on) are left out and reported.
 */

import { compareText } from "./lists.ts";
import type { Export } from "./generated/models.ts";
import { LuaDataError, parseSavedVariables, type LuaTable } from "./luadata.ts";
import { exportValidator, knownTopics, resolveRef, rootSchema, type Schema } from "./schema.ts";

export type { Export };

export const GLOBAL_NAME = "ESOExporterData";
export const SCHEMA_VERSION = 1;
const PARTS = "$parts";
// The envelope's "any saved value" definition. It applies to all topic data and allows every
// shape, so it says nothing about which empty tables are lists and would hide what the topic says.
const ANY_VALUE = "#/$defs/value";

/** The file is not an export this tool can read. */
export class ExportError extends Error {
  override name = "ExportError";
}

export interface Normalized {
  export: Export;
  /** Ids of the topics left out because this version has no schema for them, sorted. */
  skippedTopics: string[];
}

function isTable(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/** The schema and everything that applies to the same value through `$ref` and `anyOf`. */
function expand(schema: Schema, found: Schema[] = []): Schema[] {
  const { node, base } = schema;
  found.push(schema);
  if (node.$ref !== undefined && node.$ref !== ANY_VALUE) {
    expand(resolveRef(node.$ref, base), found);
  }
  for (const branch of node.anyOf ?? []) expand({ node: branch, base }, found);
  return found;
}

/** Whether an empty table is a list: a list is allowed and a non-empty object is not. */
function isList(schemas: Schema[]): boolean {
  const openObject = schemas.some(({ node }) => node.type === "object" && node.maxProperties !== 0);
  return !openObject && schemas.some(({ node }) => node.type === "array");
}

function childSchemas(schemas: Schema[], key: string): Schema[] {
  return schemas.flatMap(({ node, base }) => {
    const properties = node.properties ?? {};
    const child = Object.hasOwn(properties, key) ? properties[key] : node.additionalProperties;
    return typeof child === "object" ? [{ node: child, base }] : [];
  });
}

/** A copy of `value` as it was before the game saved it, as far as `schemas` can tell. */
function restore(value: unknown, schemas: Schema[]): unknown {
  const applying = schemas.flatMap((schema) => expand(schema));
  if (isTable(value)) {
    const keys = Object.keys(value);
    if (keys.length === 1 && keys[0] === PARTS) {
      const parts = value[PARTS];
      if (!Array.isArray(parts) || !parts.every((part) => typeof part === "string")) {
        throw new ExportError("the export holds a $parts table that is not a list of strings");
      }
      return parts.join("");
    }
    if (keys.length === 0 && isList(applying)) return [];
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [key, restore(item, childSchemas(applying, key))]),
    );
  }
  if (Array.isArray(value)) {
    const items = applying.flatMap(({ node, base }) =>
      node.items ? [{ node: node.items, base }] : [],
    );
    return value.map((item) => restore(item, items));
  }
  if (typeof value === "number" && !Number.isFinite(value)) {
    throw new ExportError("the export holds a number that is not finite");
  }
  return value;
}

function validate(data: unknown): void {
  const validator = exportValidator();
  if (validator(data)) return;
  // A failed `anyOf` reports every branch; the deepest error is the one that says what is wrong.
  const depth = (path: string) => path.split("/").length;
  const [error] = [...(validator.errors ?? [])].sort(
    (a, b) => depth(b.instancePath) - depth(a.instancePath),
  );
  const where = error?.instancePath.slice(1).replaceAll("/", ".") || "the top level";
  throw new ExportError(`not a valid export at ${where}: ${error?.message?.slice(0, 200)}`);
}

/** Validate the parsed `ESOExporterData` table and return its normalized form. */
export function normalize(data: unknown): Normalized {
  const meta = isTable(data) ? data["meta"] : undefined;
  const version = isTable(meta) ? meta["schema"] : undefined;
  if (Number.isInteger(version) && version !== SCHEMA_VERSION) {
    throw new ExportError(
      `the export uses schema ${String(version)}; this tool reads schema ${SCHEMA_VERSION}`,
    );
  }
  validate(data);

  const result = restore(data, [rootSchema]) as Export;
  const skipped = new Set<string>();
  const scopes = [result.account, ...Object.values(result.characters ?? {})];
  for (const scope of scopes) {
    if (!scope) continue;
    for (const id of Object.keys(scope.topics)) {
      if (knownTopics.has(id)) continue;
      skipped.add(id);
      delete scope.topics[id];
    }
  }
  return { export: result, skippedTopics: [...skipped].sort() };
}

/** Read and normalize the content of a SavedVariables file. The file is never executed. */
export function loadExport(source: Uint8Array | string): Normalized {
  let globals: LuaTable;
  try {
    globals = parseSavedVariables(source);
  } catch (error) {
    if (!(error instanceof LuaDataError)) throw error;
    throw new ExportError(`not a SavedVariables file: ${error.message}`, { cause: error });
  }
  const data = globals[GLOBAL_NAME];
  if (!isTable(data)) throw new ExportError(`the file has no ${GLOBAL_NAME} table`);
  return normalize(data);
}

/**
 * `value` as JSON.stringify writes it with an indent of 2, but with every object's keys sorted as
 * text. An object lists integer-like keys first and by number however they were added, so sorting a
 * copy of it and stringifying that would order the name tables differently from Python.
 */
function write(value: unknown, indent: string): string {
  const inner = `${indent}  `;
  let open = "{";
  let close = "}";
  let items: string[];
  if (Array.isArray(value)) {
    [open, close] = ["[", "]"];
    items = value.map((item) => write(item, inner));
  } else if (isTable(value)) {
    items = Object.keys(value)
      .sort(compareText)
      .map((key) => `${JSON.stringify(key)}: ${write(value[key], inner)}`);
  } else {
    return JSON.stringify(value);
  }
  if (!items.length) return open + close;
  return `${open}\n${inner}${items.join(`,\n${inner}`)}\n${indent}${close}`;
}

/** The normalized model as JSON text, with sorted keys so output is stable. */
export function toJson(data: Export): string {
  return `${write(data, "")}\n`;
}
